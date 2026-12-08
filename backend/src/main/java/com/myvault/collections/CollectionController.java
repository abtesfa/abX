package com.myvault.collections;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.core.Authentication;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/collections")
public class CollectionController {
  private final JdbcTemplate jdbc;

  public CollectionController(JdbcTemplate jdbc) {
    this.jdbc = jdbc;
  }

  @GetMapping("/sync")
  public List<Map<String, Object>> syncList(Authentication authentication) {
    return jdbc.queryForList(
        "SELECT id, name, description, vault_id AS vaultId, "
            + "is_deleted AS deleted, created_at AS createdAt, "
            + "updated_at AS updatedAt "
            + "FROM collections WHERE user_id = ? "
            + "ORDER BY updated_at DESC",
        userId(authentication));
  }

  public record CollectionSync(
      String id,
      String name,
      String description,
      String vaultId,
      boolean deleted,
      String createdAt,
      String updatedAt
  ) {}

  @PostMapping("/sync")
  @Transactional
  public Map<String, Object> sync(
      Authentication authentication,
      @RequestBody CollectionSync request
  ) {
    Long userId = userId(authentication);
    if (request == null
        || request.id() == null || request.id().isBlank()
        || request.name() == null || request.name().isBlank()) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "Collection ID and name are required.");
    }

    Integer owned = jdbc.queryForObject(
        "SELECT COUNT(*) FROM collections WHERE id = ? AND user_id = ?",
        Integer.class,
        request.id(),
        userId);

    if (owned != null && owned > 0) {
      jdbc.update(
          "UPDATE collections SET name = ?, description = ?, vault_id = ?, "
              + "is_deleted = ?, updated_at = COALESCE(?, CURRENT_TIMESTAMP) "
              + "WHERE id = ? AND user_id = ?",
          request.name().trim(),
          request.description(),
          request.vaultId(),
          request.deleted(),
          timestamp(request.updatedAt()),
          request.id(),
          userId);
    } else {
      Integer exists = jdbc.queryForObject(
          "SELECT COUNT(*) FROM collections WHERE id = ?",
          Integer.class,
          request.id());
      if (exists != null && exists > 0) {
        throw new ResponseStatusException(
            HttpStatus.FORBIDDEN, "You do not own this collection.");
      }
      jdbc.update(
          "INSERT INTO collections "
              + "(id, user_id, name, description, vault_id, is_deleted, "
              + "created_at, updated_at) "
              + "VALUES (?, ?, ?, ?, ?, ?, COALESCE(?, CURRENT_TIMESTAMP), "
              + "COALESCE(?, CURRENT_TIMESTAMP))",
          request.id(),
          userId,
          request.name().trim(),
          request.description(),
          request.vaultId(),
          request.deleted(),
          timestamp(request.createdAt()),
          timestamp(request.updatedAt()));
    }

    return ownedCollection(request.id(), userId);
  }

  @GetMapping("/{collectionId}/items/sync")
  public List<Map<String, Object>> items(
      Authentication authentication,
      @PathVariable String collectionId
  ) {
    ownedCollection(collectionId, userId(authentication));
    return jdbc.queryForList(
        "SELECT item_id AS itemId, item_type AS itemType, "
            + "created_at AS createdAt "
            + "FROM collection_items WHERE collection_id = ? "
            + "ORDER BY created_at ASC",
        collectionId);
  }

  public record CollectionItem(String itemId, String itemType) {}
  public record CollectionItemsSync(List<CollectionItem> items) {}

  @PostMapping("/{collectionId}/items/sync")
  @Transactional
  public List<Map<String, Object>> syncItems(
      Authentication authentication,
      @PathVariable String collectionId,
      @RequestBody CollectionItemsSync request
  ) {
    Long userId = userId(authentication);
    ownedCollection(collectionId, userId);

    List<CollectionItem> items =
        request == null || request.items() == null
            ? List.of() : request.items();

    jdbc.update(
        "DELETE FROM collection_items WHERE collection_id = ?",
        collectionId);

    for (CollectionItem item : items) {
      if (item == null || item.itemId() == null || item.itemId().isBlank()
          || item.itemType() == null || item.itemType().isBlank()) {
        continue;
      }
      validateItem(userId, item);
      jdbc.update(
          "INSERT INTO collection_items "
              + "(collection_id, item_id, item_type, created_at) "
              + "VALUES (?, ?, ?, CURRENT_TIMESTAMP)",
          collectionId,
          item.itemId(),
          item.itemType());
    }

    return items(authentication, collectionId);
  }

  private void validateItem(Long userId, CollectionItem item) {
    String sql = switch (item.itemType()) {
      case "note" ->
          "SELECT COUNT(*) FROM notes WHERE id = ? AND user_id = ? AND is_deleted = FALSE";
      case "document", "photo", "video" ->
          "SELECT COUNT(*) FROM vault_items WHERE id = ? AND user_id = ? "
              + "AND item_type = ? AND is_deleted = FALSE";
      case "bookmark" ->
          "SELECT COUNT(*) FROM bookmarks WHERE id = ? AND user_id = ? AND is_deleted = FALSE";
      default -> throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "Unsupported collection item type.");
    };

    Integer count = item.itemType().equals("document")
            || item.itemType().equals("photo")
            || item.itemType().equals("video")
        ? jdbc.queryForObject(
            sql, Integer.class, item.itemId(), userId, item.itemType())
        : jdbc.queryForObject(sql, Integer.class, item.itemId(), userId);

    if (count == null || count == 0) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST,
          "A collection item does not belong to this account or is unavailable.");
    }
  }

  private Map<String, Object> ownedCollection(String id, Long userId) {
    List<Map<String, Object>> rows = jdbc.queryForList(
        "SELECT id, name, description, vault_id AS vaultId, "
            + "is_deleted AS deleted, created_at AS createdAt, "
            + "updated_at AS updatedAt "
            + "FROM collections WHERE id = ? AND user_id = ?",
        id, userId);
    if (rows.isEmpty()) {
      throw new ResponseStatusException(HttpStatus.NOT_FOUND);
    }
    return rows.get(0);
  }

  private Long userId(Authentication authentication) {
    return Long.valueOf(authentication.getName());
  }

  private Timestamp timestamp(String value) {
    if (value == null || value.isBlank()) return null;
    try {
      return Timestamp.from(Instant.parse(value));
    } catch (RuntimeException exception) {
      return null;
    }
  }
}
