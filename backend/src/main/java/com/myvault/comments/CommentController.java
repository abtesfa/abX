package com.myvault.comments;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/comments")
public class CommentController {
  private final CommentService service;

  public CommentController(CommentService service) {
    this.service = service;
  }

  public record CreateComment(
      String id,
      @NotBlank String itemId,
      @NotBlank String itemType,
      String vaultId,
      String parentCommentId,
      @NotBlank @Size(max = 4000) String body
  ) {}

  public record UpdateComment(@NotBlank @Size(max = 4000) String body) {}

  public record SyncComment(
      String id,
      @NotBlank String itemId,
      @NotBlank String itemType,
      String vaultId,
      String parentCommentId,
      @NotBlank @Size(max = 4000) String body,
      Instant createdAt,
      Instant updatedAt,
      Instant deletedAt,
      int version
  ) {}

  @GetMapping
  public List<Comment> list(
      Authentication authentication,
      @RequestParam String itemId,
      @RequestParam String itemType,
      @RequestParam(required = false) String vaultId,
      @RequestParam(defaultValue = "false") boolean newestFirst
  ) {
    return service.list(userId(authentication), itemId, itemType, vaultId, newestFirst);
  }

  @GetMapping("/count")
  public long count(
      Authentication authentication,
      @RequestParam String itemId,
      @RequestParam String itemType,
      @RequestParam(required = false) String vaultId
  ) {
    return service.count(userId(authentication), itemId, itemType, vaultId);
  }

  @PostMapping
  public Comment create(Authentication authentication, @Valid @RequestBody CreateComment input) {
    return service.create(userId(authentication), input.id(), input.itemId(),
        input.itemType(), input.vaultId(), input.parentCommentId(), input.body());
  }

  @GetMapping("/sync")
  public List<Comment> syncList(Authentication authentication) {
    return service.syncList(userId(authentication));
  }

  @PostMapping("/sync")
  public Comment sync(Authentication authentication, @Valid @RequestBody SyncComment input) {
    return service.sync(userId(authentication), input.id(), input.itemId(), input.itemType(),
        input.vaultId(), input.parentCommentId(), input.body(), input.createdAt(),
        input.updatedAt(), input.deletedAt(), input.version());
  }

  @PostMapping("/{id}/replies")
  public Comment reply(
      Authentication authentication,
      @PathVariable String id,
      @Valid @RequestBody UpdateComment input
  ) {
    Comment parent = service.repliesParent(userId(authentication), id);
    return service.create(userId(authentication), null, parent.getItemId(),
        parent.getItemType(), parent.getVaultId(), id, input.body());
  }

  @GetMapping("/{id}/replies")
  public List<Comment> replies(Authentication authentication, @PathVariable String id) {
    return service.replies(userId(authentication), id);
  }

  @PatchMapping("/{id}")
  public Comment update(
      Authentication authentication,
      @PathVariable String id,
      @Valid @RequestBody UpdateComment input
  ) {
    return service.update(userId(authentication), id, input.body());
  }

  @DeleteMapping("/{id}")
  public void delete(Authentication authentication, @PathVariable String id) {
    service.delete(userId(authentication), id);
  }

  private Long userId(Authentication authentication) {
    return Long.valueOf(authentication.getName());
  }
}
