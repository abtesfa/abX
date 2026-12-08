package com.myvault.bookmarks;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface BookmarkRepository extends JpaRepository<Bookmark, String> {
  List<Bookmark> findByUserIdOrderByUpdatedAtDesc(Long userId);
}
