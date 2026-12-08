package com.myvault.vaults;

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
@RequestMapping("/api/vaults")
public class VaultController {
  private final JdbcTemplate jdbc;

  public VaultController(JdbcTemplate jdbc) {
    this.jdbc = jdbc;
  }

  @GetMapping("/sync")
  public List<Map<String, Object>> syncList(Authentication authentication) {
    Long userId = userId(authentication);
    return jdbc.queryForList(
        "SELECT v.id, v.name, v.description, "
            + "v.owner_user_id AS ownerId, v.is_personal AS isPersonal, "
            + "v.is_deleted AS deleted, v.created_at AS createdAt, "
            + "v.updated_at AS updatedAt, m.status AS memberStatus "
            + "FROM vaults v "
            + "LEFT JOIN vault_members m ON m.vault_id = v.id "
            + "AND m.user_id = ? "
            + "WHERE v.owner_user_id = ? OR m.user_id = ?",
        userId, userId, userId);
  }

  public record VaultSync(
      String id,
      String name,
      String description,
      boolean isPersonal,
      boolean deleted,
      String createdAt,
      String updatedAt
  ) {}

  @PostMapping("/sync")
  @Transactional
  public Map<String, Object> sync(
      Authentication authentication,
      @RequestBody VaultSync request
  ) {
    Long userId = userId(authentication);
    if (request == null
        || request.id() == null || request.id().isBlank()
        || request.name() == null || request.name().isBlank()) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "Vault ID and name are required.");
    }

    Integer owned = jdbc.queryForObject(
        "SELECT COUNT(*) FROM vaults WHERE id = ? AND owner_user_id = ?",
        Integer.class,
        request.id(),
        userId);

    if (owned != null && owned > 0) {
      jdbc.update(
          "UPDATE vaults SET name = ?, description = ?, is_personal = ?, "
              + "is_deleted = ?, updated_at = COALESCE(?, CURRENT_TIMESTAMP) "
              + "WHERE id = ? AND owner_user_id = ?",
          request.name().trim(),
          request.description(),
          request.isPersonal(),
          request.deleted(),
          timestamp(request.updatedAt()),
          request.id(),
          userId);
    } else {
      Integer exists = jdbc.queryForObject(
          "SELECT COUNT(*) FROM vaults WHERE id = ?",
          Integer.class,
          request.id());
      if (exists != null && exists > 0) {
        throw new ResponseStatusException(
            HttpStatus.FORBIDDEN, "You do not own this vault.");
      }
      jdbc.update(
          "INSERT INTO vaults "
              + "(id, owner_user_id, name, description, is_personal, "
              + "is_deleted, created_at, updated_at) "
              + "VALUES (?, ?, ?, ?, ?, ?, COALESCE(?, CURRENT_TIMESTAMP), "
              + "COALESCE(?, CURRENT_TIMESTAMP))",
          request.id(),
          userId,
          request.name().trim(),
          request.description(),
          request.isPersonal(),
          request.deleted(),
          timestamp(request.createdAt()),
          timestamp(request.updatedAt()));
    }

    return jdbc.queryForMap(
        "SELECT id, name, description, owner_user_id AS ownerId, "
            + "is_personal AS isPersonal, is_deleted AS deleted, "
            + "created_at AS createdAt, updated_at AS updatedAt "
            + "FROM vaults WHERE id = ? AND owner_user_id = ?",
        request.id(), userId);
  }

  @GetMapping("/{vaultId}/members/sync")
  public List<Map<String, Object>> members(
      Authentication authentication,
      @PathVariable String vaultId
  ) {
    Long userId = userId(authentication);
    requireAccess(vaultId, userId);
    return jdbc.queryForList(
        "SELECT CAST(vm.user_id AS CHAR) AS id, "
            + "CAST(vm.user_id AS CHAR) AS userId, "
            + "u.email, u.full_name AS fullName, vm.role, vm.status, "
            + "vm.created_at AS addedAt, vm.updated_at AS updatedAt "
            + "FROM vault_members vm "
            + "JOIN users u ON u.id = vm.user_id "
            + "WHERE vm.vault_id = ? "
            + "ORDER BY vm.created_at ASC",
        vaultId);
  }

  public record MemberSync(String userId, String role, String status) {}

  @PostMapping("/{vaultId}/members/sync")
  @Transactional
  public Map<String, Object> syncMember(
      Authentication authentication,
      @PathVariable String vaultId,
      @RequestBody MemberSync request
  ) {
    Long ownerId = userId(authentication);
    if (request == null) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "Member details are required.");
    }
    boolean removing = request.status() != null
        && request.status().equals("removed");
    requireOwner(vaultId, ownerId, removing);
    if (request.userId() == null || request.userId().isBlank()) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "Member account ID is required.");
    }

    Long memberId;
    try {
      memberId = Long.valueOf(request.userId().trim());
    } catch (NumberFormatException exception) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "Member account ID must be numeric.");
    }

    String role = request.role() == null ? "viewer" : request.role();
    if (!List.of("viewer", "editor", "admin", "member").contains(role)) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "Unsupported vault member role.");
    }
    String status = request.status() == null ? "invited" : request.status();
    if (!List.of("active", "invited", "removed").contains(status)) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "Unsupported vault member status.");
    }
    if (memberId.equals(ownerId)) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "The vault owner is already a member.");
    }

    Integer userExists = jdbc.queryForObject(
        "SELECT COUNT(*) FROM users WHERE id = ?",
        Integer.class,
        memberId);
    if (userExists == null || userExists == 0) {
      throw new ResponseStatusException(
          HttpStatus.NOT_FOUND, "No account exists with that user ID.");
    }

    jdbc.update(
        "INSERT INTO vault_members "
            + "(vault_id, user_id, role, status, created_at, updated_at) "
            + "VALUES (?, ?, ?, ?, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP) "
            + "ON DUPLICATE KEY UPDATE role = VALUES(role), "
            + "status = VALUES(status), updated_at = CURRENT_TIMESTAMP",
        vaultId, memberId, role, status);

    return jdbc.queryForMap(
        "SELECT CAST(vm.user_id AS CHAR) AS id, "
            + "CAST(vm.user_id AS CHAR) AS userId, "
            + "u.email, u.full_name AS fullName, vm.role, vm.status, "
            + "vm.created_at AS addedAt, vm.updated_at AS updatedAt "
            + "FROM vault_members vm JOIN users u ON u.id = vm.user_id "
            + "WHERE vm.vault_id = ? AND vm.user_id = ?",
        vaultId, memberId);
  }

  private void requireAccess(String vaultId, Long userId) {
    Integer count = jdbc.queryForObject(
        "SELECT COUNT(*) FROM vaults v "
            + "LEFT JOIN vault_members m ON m.vault_id = v.id "
            + "AND m.user_id = ? AND m.status = 'active' "
            + "WHERE v.id = ? AND v.is_deleted = FALSE "
            + "AND (v.owner_user_id = ? OR m.user_id = ?)",
        Integer.class, userId, vaultId, userId, userId);
    if (count == null || count == 0) {
      throw new ResponseStatusException(HttpStatus.NOT_FOUND);
    }
  }

  private void requireOwner(
      String vaultId,
      Long userId,
      boolean allowDeleted
  ) {
    Integer count = jdbc.queryForObject(
        "SELECT COUNT(*) FROM vaults "
            + "WHERE id = ? AND owner_user_id = ? "
            + (allowDeleted ? "" : "AND is_deleted = FALSE"),
        Integer.class, vaultId, userId);
    if (count == null || count == 0) {
      throw new ResponseStatusException(
          HttpStatus.FORBIDDEN, "Only the vault owner can manage members.");
    }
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
