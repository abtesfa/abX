
package com.myvault.folders;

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
@RequestMapping("/api/folders")
public class FolderController {

  private final JdbcTemplate jdbc;

  public FolderController(JdbcTemplate jdbc) {
    this.jdbc = jdbc;
  }

  @GetMapping("/sync")
  public List<Map<String, Object>> syncList(
      Authentication authentication
  ) {
    return jdbc.queryForList(
        "SELECT id, name, parent_id AS parentId, vault_id AS vaultId, "
            + "is_deleted AS deleted, created_at AS createdAt, "
            + "updated_at AS updatedAt "
            + "FROM folders WHERE user_id = ? ORDER BY updated_at ASC",
        userId(authentication));
  }

  public record FolderSync(
      String id,
      String name,
      String parentId,
      String vaultId,
      boolean deleted,
      String createdAt,
      String updatedAt
  ) {}

  @PostMapping("/sync")
  @Transactional
  public Map<String, Object> sync(
      Authentication authentication,
      @RequestBody FolderSync request
  ) {
    Long userId = userId(authentication);

    // Validate the request first.
    if (request == null
        || request.id() == null
        || request.id().isBlank()
        || request.name() == null
        || request.name().isBlank()) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST,
          "Folder ID and name are required.");
    }

    // Validate vault and parent access for active folders.
    // Deleted folders must still be allowed to synchronize.
    if (!request.deleted()) {

      if (request.vaultId() != null
          && !request.vaultId().isBlank()) {
        requireVaultAccess(request.vaultId(), userId);
      }

      if (request.parentId() != null
          && !request.parentId().isBlank()) {

        Integer parentExists = jdbc.queryForObject(
            "SELECT COUNT(*) FROM folders "
                + "WHERE id = ? AND user_id = ? "
                + "AND is_deleted = FALSE AND vault_id <=> ?",
            Integer.class,
            request.parentId(),
            userId,
            request.vaultId());

        if (parentExists == null || parentExists == 0) {
          throw new ResponseStatusException(
              HttpStatus.FORBIDDEN,
              "Parent folder is unavailable or inaccessible.");
        }
      }
    }

    // Check whether this folder already belongs to the user.
    Integer owned = jdbc.queryForObject(
        "SELECT COUNT(*) FROM folders WHERE id = ? AND user_id = ?",
        Integer.class,
        request.id(),
        userId);

    if (owned != null && owned > 0) {

      // Update the existing folder.
      jdbc.update(
          "UPDATE folders SET name = ?, parent_id = ?, vault_id = ?, "
              + "is_deleted = ?, updated_at = COALESCE(?, CURRENT_TIMESTAMP) "
              + "WHERE id = ? AND user_id = ?",
          request.name().trim(),
          request.parentId(),
          request.vaultId(),
          request.deleted(),
          timestamp(request.updatedAt()),
          request.id(),
          userId);

    } else {

      // Prevent another user's folder ID from being reused.
      Integer exists = jdbc.queryForObject(
          "SELECT COUNT(*) FROM folders WHERE id = ?",
          Integer.class,
          request.id());

      if (exists != null && exists > 0) {
        throw new ResponseStatusException(
            HttpStatus.FORBIDDEN,
            "You do not own this folder.");
      }

      // Insert a new folder.
      jdbc.update(
          "INSERT INTO folders "
              + "(id, user_id, name, parent_id, vault_id, is_deleted, "
              + "created_at, updated_at) "
              + "VALUES (?, ?, ?, ?, ?, ?, "
              + "COALESCE(?, CURRENT_TIMESTAMP), "
              + "COALESCE(?, CURRENT_TIMESTAMP))",
          request.id(),
          userId,
          request.name().trim(),
          request.parentId(),
          request.vaultId(),
          request.deleted(),
          timestamp(request.createdAt()),
          timestamp(request.updatedAt()));
    }

    // Return the saved folder.
    return jdbc.queryForMap(
        "SELECT id, name, parent_id AS parentId, vault_id AS vaultId, "
            + "is_deleted AS deleted, created_at AS createdAt, "
            + "updated_at AS updatedAt "
            + "FROM folders WHERE id = ? AND user_id = ?",
        request.id(),
        userId);
  }

  // Check whether the current user owns or is an active member of the vault.
  private void requireVaultAccess(String vaultId, Long userId) {

    Integer count = jdbc.queryForObject(
        "SELECT COUNT(*) FROM vaults v "
            + "LEFT JOIN vault_members m ON m.vault_id = v.id "
            + "AND m.user_id = ? AND m.status = 'active' "
            + "WHERE v.id = ? AND v.is_deleted = FALSE "
            + "AND (v.owner_user_id = ? OR m.user_id = ?)",
        Integer.class,
        userId,
        vaultId,
        userId,
        userId);

    if (count == null || count == 0) {
      throw new ResponseStatusException(
          HttpStatus.FORBIDDEN,
          "Vault access denied.");
    }
  }

  private Long userId(Authentication authentication) {
    return Long.valueOf(authentication.getName());
  }

  private Timestamp timestamp(String value) {
    if (value == null || value.isBlank()) {
      return null;
    }

    try {
      return Timestamp.from(Instant.parse(value));
    } catch (RuntimeException exception) {
      return null;
    }
  }
}
