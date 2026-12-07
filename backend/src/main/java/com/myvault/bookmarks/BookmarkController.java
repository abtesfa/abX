package com.myvault.bookmarks;

import java.time.Instant;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/bookmarks")
public class BookmarkController {
  private final BookmarkRepository bookmarks;

  public BookmarkController(BookmarkRepository bookmarks) {
    this.bookmarks = bookmarks;
  }

  @GetMapping("/sync")
  public List<Bookmark> listForSync(Authentication authentication) {
    return bookmarks.findByUserIdOrderByUpdatedAtDesc(userId(authentication));
  }

  @PostMapping("/sync")
  public Bookmark upsert(Authentication authentication, @RequestBody BookmarkInput input) {
    Long userId = userId(authentication);
    if (input.id() == null || input.id().isBlank()) {
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Bookmark ID is required.");
    }

    Bookmark bookmark = bookmarks.findById(input.id()).orElseGet(Bookmark::new);
    if (bookmark.getUserId() != null && !bookmark.getUserId().equals(userId)) {
      throw new ResponseStatusException(HttpStatus.FORBIDDEN);
    }

    bookmark.setId(input.id());
    bookmark.setUserId(userId);
    bookmark.setTitle(input.title());
    bookmark.setUrl(input.url());
    bookmark.setDescription(input.description());
    bookmark.setCategory(input.category() == null ? "Other" : input.category());
    bookmark.setFavorite(input.isFavorite());
    bookmark.setDeleted(input.isDeleted());
    bookmark.setVaultId(input.vaultId());
    bookmark.setCreatedAt(input.createdAt() == null ? Instant.now() : input.createdAt());
    bookmark.setUpdatedAt(input.updatedAt() == null ? Instant.now() : input.updatedAt());

    return bookmarks.save(bookmark);
  }

  private Long userId(Authentication authentication) {
    return Long.valueOf(authentication.getName());
  }

  public record BookmarkInput(
      String id,
      String title,
      String url,
      String description,
      String category,
      boolean isFavorite,
      boolean isDeleted,
      String vaultId,
      Instant createdAt,
      Instant updatedAt
  ) {}
}
