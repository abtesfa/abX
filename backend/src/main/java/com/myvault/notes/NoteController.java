package com.myvault.notes;
import org.springframework.web.bind.annotation.*;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.server.ResponseStatusException;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
@RestController @RequestMapping("/api/notes")
public class NoteController {
 private final NoteRepository repo;
 public NoteController(NoteRepository repo){this.repo=repo;}
 @GetMapping public List<Note> list(Authentication authentication){return repo.findByUserIdAndDeletedFalseOrderByUpdatedAtDesc(userId(authentication));}
 @GetMapping("/sync") public List<Note> syncList(Authentication authentication){return repo.findByUserIdOrderByUpdatedAtDesc(userId(authentication));}
 @PostMapping("/sync") public Note sync(Authentication authentication,@RequestBody Note input){
   Long userId=userId(authentication);
   if(input.getId()==null||input.getId().isBlank()) throw new ResponseStatusException(HttpStatus.BAD_REQUEST,"Note ID is required.");
   Note note=repo.findById(input.getId()).orElseGet(Note::new);
   if(note.getUserId()!=null&&!note.getUserId().equals(userId)) throw new ResponseStatusException(HttpStatus.FORBIDDEN);
   note.setId(input.getId()); note.setUserId(userId); note.setTitle(input.getTitle()); note.setContent(input.getContent());
   note.setCategory(input.getCategory()==null?"Personal":input.getCategory()); note.setDescription(input.getDescription());
   note.setFavorite(input.isFavorite()); note.setDeleted(input.isDeleted()); note.setVaultId(input.getVaultId());
   note.setCreatedAt(input.getCreatedAt()==null?Instant.now():input.getCreatedAt());
   note.setUpdatedAt(input.getUpdatedAt()==null?Instant.now():input.getUpdatedAt());
   return repo.save(note);
 }
 @PostMapping public Note save(Authentication authentication,@RequestBody Note note){
   note.setId(note.getId()==null||note.getId().isBlank()?UUID.randomUUID().toString():note.getId());
   note.setUserId(userId(authentication)); note.setUpdatedAt(Instant.now()); return repo.save(note);
 }
 @PutMapping("/{id}") public Note update(Authentication authentication,@PathVariable String id,@RequestBody Note input){
   Note note=ownedNote(authentication,id); note.setTitle(input.getTitle()); note.setContent(input.getContent());
   note.setFavorite(input.isFavorite()); note.setUpdatedAt(Instant.now()); return repo.save(note);
 }
 @DeleteMapping("/{id}") public void delete(Authentication authentication,@PathVariable String id){
   Note note=ownedNote(authentication,id); note.setDeleted(true); note.setUpdatedAt(Instant.now()); repo.save(note);
 }
 private Note ownedNote(Authentication authentication,String id){
   return repo.findById(id).filter(n->n.getUserId().equals(userId(authentication))&&!n.isDeleted())
     .orElseThrow(()->new ResponseStatusException(HttpStatus.NOT_FOUND));
 }
 private Long userId(Authentication authentication){return Long.valueOf(authentication.getName());}
}
