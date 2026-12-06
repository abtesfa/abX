package com.myvault.tasks;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import java.util.*;
@RestController
@RequestMapping("/api/tasks")
public class TaskController {
 private final TaskRepository repo;
 public TaskController(TaskRepository r){repo=r;}
 @GetMapping public List<Task> list(Authentication authentication){return repo.findByUserIdAndDeletedFalseOrderByDueAtAsc(userId(authentication));}
 @PostMapping public Task create(Authentication authentication,@RequestBody Task task){
   task.setId(task.getId()==null||task.getId().isBlank()?UUID.randomUUID().toString():task.getId());
   task.setUserId(userId(authentication));return repo.save(task);
 }
 @PutMapping("/{id}") public Task update(Authentication authentication,@PathVariable String id,@RequestBody Task input){
   Task task=ownedTask(authentication,id);task.setTitle(input.getTitle());task.setDescription(input.getDescription());
   task.setDueAt(input.getDueAt());task.setPriority(input.getPriority());task.setCompleted(input.isCompleted());
   task.setLinkedItemId(input.getLinkedItemId());task.setLinkedItemType(input.getLinkedItemType());return repo.save(task);
 }
 @DeleteMapping("/{id}") public void delete(Authentication authentication,@PathVariable String id){
   Task task=ownedTask(authentication,id);task.setDeleted(true);repo.save(task);
 }
 private Task ownedTask(Authentication authentication,String id){
   return repo.findById(id).filter(t->t.getUserId().equals(userId(authentication))&&!t.isDeleted())
     .orElseThrow(()->new ResponseStatusException(HttpStatus.NOT_FOUND));
 }
 private Long userId(Authentication authentication){return Long.valueOf(authentication.getName());}
}
