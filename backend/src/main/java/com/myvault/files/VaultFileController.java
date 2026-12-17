
package com.myvault.files;

import java.io.IOException;
import java.time.Instant;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/files")
public class VaultFileController {

  private final VaultFileRepository files;
  private final JdbcTemplate jdbc;
  private final VaultFileContentRepository contents;

 public VaultFileController(
    VaultFileRepository files,
    VaultFileContentRepository contents,
    JdbcTemplate jdbc
) {
  this.files = files;
  this.contents = contents;
  this.jdbc = jdbc;
}

  @GetMapping
  public List<VaultFile> list(Authentication authentication) {
    List<VaultFile> results =
        files.findByUserIdAndDeletedFalse(userId(authentication));
    setContentFlags(results);
    return results;
  }

  @GetMapping("/sync")
  public List<VaultFile> syncList(Authentication authentication) {
    List<VaultFile> results =
        files.findByUserIdOrderByUpdatedAtDesc(userId(authentication));
    setContentFlags(results);
    return results;
  }

  @PostMapping(
      value = "/sync",
      consumes = MediaType.MULTIPART_FORM_DATA_VALUE
  )
  @Transactional
  public VaultFile sync(
      Authentication authentication,
      @RequestPart("metadata") FileSyncMetadata metadata,
      @RequestPart(value = "file", required = false) MultipartFile content
  ) throws IOException {

    Long userId = userId(authentication);

    if (metadata == null
        || metadata.id() == null
        || metadata.id().isBlank()) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "File ID is required.");
    }

    if (metadata.itemType() == null
        || !List.of("document", "photo", "video")
            .contains(metadata.itemType())) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "Unsupported file type.");
    }

    if (content != null && content.getSize() > 100L * 1024 * 1024) {
      throw new ResponseStatusException(
          HttpStatus.PAYLOAD_TOO_LARGE,
          "Files must be 100 MB or smaller.");
    }

    if ((metadata.title() == null || metadata.title().isBlank())
        && (metadata.fileName() == null || metadata.fileName().isBlank())) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST,
          "A file name or title is required.");
    }

    VaultFile item = files.findById(metadata.id())
        .orElseGet(VaultFile::new);

    // Prevent another user from reusing an existing file ID.
    if (item.getUserId() != null
        && !item.getUserId().equals(userId)) {
      throw new ResponseStatusException(
          HttpStatus.FORBIDDEN, "You do not own this file.");
    }

    validateReferences(
        metadata.folderId(),
        metadata.vaultId(),
        userId,
        metadata.deleted());

    item.setId(metadata.id());
    item.setUserId(userId);
    item.setItemType(metadata.itemType());
    item.setTitle(
        metadata.title() == null || metadata.title().isBlank()
            ? metadata.fileName()
            : metadata.title());
    item.setFileName(metadata.fileName());
    item.setMimeType(metadata.mimeType());
    item.setSizeBytes(
        metadata.sizeBytes() == null ? 0L : metadata.sizeBytes());
    item.setFolderId(metadata.folderId());
    item.setVaultId(metadata.vaultId());
    item.setSubcategory(metadata.subcategory());
    item.setDescription(metadata.description());
    item.setFavorite(metadata.favorite());
    item.setDeleted(metadata.deleted());
    item.setCreatedAt(
        metadata.createdAt() == null
            ? Instant.now()
            : metadata.createdAt());
    item.setUpdatedAt(
        metadata.updatedAt() == null
            ? Instant.now()
            : metadata.updatedAt());

    boolean hasNewContent = content != null && !content.isEmpty();

    if (hasNewContent) {
      item.setSizeBytes(content.getSize());
    }

    item.setHasContent(
        hasNewContent || contents.existsById(item.getId()));

    VaultFile saved = files.save(item);

    if (hasNewContent) {
      contents.save(
          new VaultFileContent(saved.getId(), content.getBytes()));
      saved.setHasContent(true);
    }

    return saved;
  }

  @GetMapping("/{id}/content")
  public ResponseEntity<byte[]> content(
      Authentication authentication,
      @PathVariable String id
  ) {

    VaultFile metadata = ownedFile(authentication, id);

    VaultFileContent content = contents.findById(id)
        .orElseThrow(() -> new ResponseStatusException(
            HttpStatus.NOT_FOUND,
            "File content is unavailable."));

    MediaType type = metadata.getMimeType() == null
        ? MediaType.APPLICATION_OCTET_STREAM
        : MediaType.parseMediaType(metadata.getMimeType());

    return ResponseEntity.ok()
        .contentType(type)
        .cacheControl(CacheControl.noCache())
        .body(content.getContent());
  }

  @PostMapping("/metadata")
  @Transactional
  public VaultFile metadata(
      Authentication authentication,
      @RequestBody VaultFile file
  ) {

    if (file == null) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "File metadata is required.");
    }

    Long userId = userId(authentication);

    file.setId(
        file.getId() == null || file.getId().isBlank()
            ? UUID.randomUUID().toString()
            : file.getId());

    // Protect an existing file ID from being claimed by another user.
    VaultFile existing = files.findById(file.getId()).orElse(null);

    if (existing != null
        && !userId.equals(existing.getUserId())) {
      throw new ResponseStatusException(
          HttpStatus.FORBIDDEN, "You do not own this file.");
    }

    validateReferences(
        file.getFolderId(),
        file.getVaultId(),
        userId,
        file.isDeleted());

    file.setUserId(userId);
    file.setHasContent(contents.existsById(file.getId()));

    return files.save(file);
  }

  @PutMapping("/{id}/metadata")
  @Transactional
  public VaultFile update(
      Authentication authentication,
      @PathVariable String id,
      @RequestBody VaultFile input
  ) {

    if (input == null) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "File metadata is required.");
    }

    Long userId = userId(authentication);

    VaultFile file = ownedFile(authentication, id);

    // Validate the destination folder and vault before moving the file.
    validateReferences(
        input.getFolderId(),
        input.getVaultId(),
        userId,
        false);

    file.setTitle(input.getTitle());
    file.setItemType(input.getItemType());
    file.setFileName(input.getFileName());
    file.setMimeType(input.getMimeType());
    file.setSizeBytes(input.getSizeBytes());
    file.setFolderId(input.getFolderId());
    file.setVaultId(input.getVaultId());
    file.setFavorite(input.isFavorite());
    file.setHasContent(contents.existsById(id));
    file.setUpdatedAt(Instant.now());

    return files.save(file);
  }

  @DeleteMapping("/{id}")
  public void delete(
      Authentication authentication,
      @PathVariable String id
  ) {

    VaultFile file = ownedFile(authentication, id);
    file.setDeleted(true);
    file.setUpdatedAt(Instant.now());

    files.save(file);
  }

  // Validate folder ownership and vault access.
  private void validateReferences(
      String folderId,
      String vaultId,
      Long userId,
      boolean deleted
  ) {

    // Allow tombstones to synchronize even if previous access changed.
    if (deleted) {
      return;
    }

    // The user must own the vault or be an active member.
    if (vaultId != null && !vaultId.isBlank()) {
      requireVaultAccess(vaultId, userId);
    }

    // A folder must belong to this user and the same vault.
    if (folderId != null && !folderId.isBlank()) {

      Integer folderExists = jdbc.queryForObject(
          "SELECT COUNT(*) FROM folders "
              + "WHERE id = ? AND user_id = ? "
              + "AND is_deleted = FALSE AND vault_id <=> ?",
          Integer.class,
          folderId,
          userId,
          vaultId);

      if (folderExists == null || folderExists == 0) {
        throw new ResponseStatusException(
            HttpStatus.FORBIDDEN,
            "Folder is unavailable or does not belong to this vault.");
      }
    }
  }

  // Check vault ownership or active membership.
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
          HttpStatus.FORBIDDEN, "Vault access denied.");
    }
  }

  private VaultFile ownedFile(
      Authentication authentication,
      String id
  ) {

    Long userId = userId(authentication);

    return files.findById(id)
        .filter(file ->
            file.getUserId() != null
                && file.getUserId().equals(userId)
                && !file.isDeleted())
        .orElseThrow(() -> new ResponseStatusException(
            HttpStatus.NOT_FOUND));
  }

  private Long userId(Authentication authentication) {
    return Long.valueOf(authentication.getName());
  }

  private void setContentFlags(List<VaultFile> rows) {

    if (rows.isEmpty()) {
      return;
    }

    Set<String> contentIds = new HashSet<>(
        contents.findExistingIds(
            rows.stream().map(VaultFile::getId).toList()));

    rows.forEach(
        row -> row.setHasContent(contentIds.contains(row.getId())));
  }

  public record FileSyncMetadata(
      String id,
      String itemType,
      String title,
      String fileName,
      String mimeType,
      Long sizeBytes,
      String folderId,
      String vaultId,
      String subcategory,
      String description,
      boolean favorite,
      boolean deleted,
      Instant createdAt,
      Instant updatedAt
  ) {}
}
