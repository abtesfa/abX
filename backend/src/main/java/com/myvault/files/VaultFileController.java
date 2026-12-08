package com.myvault.files;

import java.io.IOException;
import java.time.Instant;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.UUID;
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
  private final VaultFileContentRepository contents;

  public VaultFileController(
      VaultFileRepository files,
      VaultFileContentRepository contents
  ) {
    this.files = files;
    this.contents = contents;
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
    if (metadata.id() == null || metadata.id().isBlank()) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "File ID is required.");
    }
    if (metadata.itemType() == null
        || !List.of("document", "photo", "video").contains(metadata.itemType())) {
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
          HttpStatus.BAD_REQUEST, "A file name or title is required.");
    }

    VaultFile item = files.findById(metadata.id()).orElseGet(VaultFile::new);
    if (item.getUserId() != null && !item.getUserId().equals(userId)) {
      throw new ResponseStatusException(HttpStatus.FORBIDDEN);
    }

    item.setId(metadata.id());
    item.setUserId(userId);
    item.setItemType(metadata.itemType());
    item.setTitle(
        metadata.title() == null || metadata.title().isBlank()
            ? metadata.fileName() : metadata.title());
    item.setFileName(metadata.fileName());
    item.setMimeType(metadata.mimeType());
    item.setSizeBytes(metadata.sizeBytes() == null ? 0L : metadata.sizeBytes());
    item.setFolderId(metadata.folderId());
    item.setVaultId(metadata.vaultId());
    item.setSubcategory(metadata.subcategory());
    item.setDescription(metadata.description());
    item.setFavorite(metadata.favorite());
    item.setDeleted(metadata.deleted());
    item.setCreatedAt(
        metadata.createdAt() == null ? Instant.now() : metadata.createdAt());
    item.setUpdatedAt(
        metadata.updatedAt() == null ? Instant.now() : metadata.updatedAt());

    boolean hasNewContent = content != null && !content.isEmpty();
    if (hasNewContent) {
      item.setSizeBytes(content.getSize());
    }
    item.setHasContent(hasNewContent || contents.existsById(item.getId()));

    VaultFile saved = files.save(item);
    if (hasNewContent) {
      contents.save(new VaultFileContent(saved.getId(), content.getBytes()));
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
            HttpStatus.NOT_FOUND, "File content is unavailable."));
    MediaType type = metadata.getMimeType() == null
        ? MediaType.APPLICATION_OCTET_STREAM
        : MediaType.parseMediaType(metadata.getMimeType());

    return ResponseEntity.ok()
        .contentType(type)
        .cacheControl(CacheControl.noCache())
        .body(content.getContent());
  }

  @PostMapping("/metadata")
  public VaultFile metadata(
      Authentication authentication,
      @RequestBody VaultFile file
  ) {
    file.setId(
        file.getId() == null || file.getId().isBlank()
            ? UUID.randomUUID().toString() : file.getId());
    file.setUserId(userId(authentication));
    file.setHasContent(contents.existsById(file.getId()));
    return files.save(file);
  }

  @PutMapping("/{id}/metadata")
  public VaultFile update(
      Authentication authentication,
      @PathVariable String id,
      @RequestBody VaultFile input
  ) {
    VaultFile file = ownedFile(authentication, id);
    file.setTitle(input.getTitle());
    file.setItemType(input.getItemType());
    file.setFileName(input.getFileName());
    file.setMimeType(input.getMimeType());
    file.setSizeBytes(input.getSizeBytes());
    file.setFolderId(input.getFolderId());
    file.setFavorite(input.isFavorite());
    file.setHasContent(contents.existsById(id));
    file.setUpdatedAt(Instant.now());
    return files.save(file);
  }

  @DeleteMapping("/{id}")
  public void delete(Authentication authentication, @PathVariable String id) {
    VaultFile file = ownedFile(authentication, id);
    file.setDeleted(true);
    file.setUpdatedAt(Instant.now());
    files.save(file);
  }

  private VaultFile ownedFile(Authentication authentication, String id) {
    return files.findById(id)
        .filter(file ->
            file.getUserId().equals(userId(authentication)) && !file.isDeleted())
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
  }

  private Long userId(Authentication authentication) {
    return Long.valueOf(authentication.getName());
  }

  private void setContentFlags(List<VaultFile> rows) {
    if (rows.isEmpty()) return;
    Set<String> contentIds = new HashSet<>(
        contents.findExistingIds(rows.stream().map(VaultFile::getId).toList()));
    rows.forEach(row -> row.setHasContent(contentIds.contains(row.getId())));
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
