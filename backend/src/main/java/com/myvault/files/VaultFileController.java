package com.myvault.files;
import org.springframework.web.bind.annotation.*;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.server.ResponseStatusException;
import java.util.List;
import java.util.UUID;
@RestController @RequestMapping("/api/files")
public class VaultFileController {
 private final VaultFileRepository repo;
 public VaultFileController(VaultFileRepository repo){this.repo=repo;}
 @GetMapping public List<VaultFile> list(Authentication authentication){return repo.findByUserIdAndDeletedFalse(userId(authentication));}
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
}
