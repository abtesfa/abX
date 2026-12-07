package com.myvault.files;
import java.io.IOException;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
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

@RestController @RequestMapping("/api/files")
public class VaultFileController {
 private final VaultFileRepository repo;
 public VaultFileController(VaultFileRepository repo){this.repo=repo;}
 @GetMapping public List<VaultFile> list(Authentication authentication){return repo.findByUserIdAndDeletedFalse(userId(authentication));}
 @GetMapping("/sync") public List<VaultFile> syncList(Authentication authentication){return repo.findByUserIdOrderByUpdatedAtDesc(userId(authentication));}
 @PostMapping(value="/sync", consumes=MediaType.MULTIPART_FORM_DATA_VALUE)
 public VaultFile sync(Authentication authentication,
     @RequestPart("metadata") FileSyncMetadata metadata,
     @RequestPart(value="file", required=false) MultipartFile content) throws IOException {
   Long userId=userId(authentication);
   if(metadata.id()==null||metadata.id().isBlank()) throw new ResponseStatusException(HttpStatus.BAD_REQUEST,"File ID is required.");
   if(!List.of("document","photo","video").contains(metadata.itemType())) throw new ResponseStatusException(HttpStatus.BAD_REQUEST,"Unsupported file type.");
   if(content!=null&&content.getSize()>100L*1024*1024) throw new ResponseStatusException(HttpStatus.PAYLOAD_TOO_LARGE,"Files must be 100 MB or smaller.");
   VaultFile item=repo.findById(metadata.id()).orElseGet(VaultFile::new);
   if(item.getUserId()!=null&&!item.getUserId().equals(userId)) throw new ResponseStatusException(HttpStatus.FORBIDDEN);
   item.setId(metadata.id()); item.setUserId(userId); item.setItemType(metadata.itemType());
   item.setTitle(metadata.title()==null||metadata.title().isBlank()?metadata.fileName():metadata.title());
   item.setFileName(metadata.fileName()); item.setMimeType(metadata.mimeType());
   item.setSizeBytes(metadata.sizeBytes()==null?0L:metadata.sizeBytes());
   item.setFolderId(metadata.folderId()); item.setVaultId(metadata.vaultId());
   item.setSubcategory(metadata.subcategory()); item.setDescription(metadata.description());
   item.setFavorite(metadata.favorite()); item.setDeleted(metadata.deleted());
   item.setCreatedAt(metadata.createdAt()==null?Instant.now():metadata.createdAt());
   item.setUpdatedAt(metadata.updatedAt()==null?Instant.now():metadata.updatedAt());
   if(content!=null&&!content.isEmpty()) { item.setContent(content.getBytes()); item.setSizeBytes(content.getSize()); }
   return repo.save(item);
 }
 @GetMapping("/{id}/content")
 public ResponseEntity<byte[]> content(Authentication authentication,@PathVariable String id) {
   VaultFile file=ownedFile(authentication,id);
   if(!file.isHasContent()) throw new ResponseStatusException(HttpStatus.NOT_FOUND,"File content is unavailable.");
   MediaType type=file.getMimeType()==null?MediaType.APPLICATION_OCTET_STREAM:MediaType.parseMediaType(file.getMimeType());
   return ResponseEntity.ok().contentType(type).cacheControl(CacheControl.noCache()).body(file.getContent());
 }
 @PostMapping("/metadata") public VaultFile metadata(Authentication authentication,@RequestBody VaultFile file){
   file.setId(file.getId()==null||file.getId().isBlank()?UUID.randomUUID().toString():file.getId());
   file.setUserId(userId(authentication));return repo.save(file);
 }
 @PutMapping("/{id}/metadata") public VaultFile update(Authentication authentication,@PathVariable String id,@RequestBody VaultFile input){
   VaultFile file=ownedFile(authentication,id); file.setTitle(input.getTitle()); file.setItemType(input.getItemType());
   file.setFileName(input.getFileName());file.setMimeType(input.getMimeType());file.setSizeBytes(input.getSizeBytes());
   file.setFolderId(input.getFolderId());file.setFavorite(input.isFavorite());return repo.save(file);
 }
 @DeleteMapping("/{id}") public void delete(Authentication authentication,@PathVariable String id){
   VaultFile file=ownedFile(authentication,id);file.setDeleted(true);repo.save(file);
 }
 private VaultFile ownedFile(Authentication authentication,String id){
   return repo.findById(id).filter(f->f.getUserId().equals(userId(authentication))&&!f.isDeleted())
     .orElseThrow(()->new ResponseStatusException(HttpStatus.NOT_FOUND));
 }
 private Long userId(Authentication authentication){return Long.valueOf(authentication.getName());}

 public record FileSyncMetadata(String id,String itemType,String title,String fileName,String mimeType,
     Long sizeBytes,String folderId,String vaultId,String subcategory,String description,
     boolean favorite,boolean deleted,Instant createdAt,Instant updatedAt) {}
}
