package com.myvault.comments;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface CommentRepository extends JpaRepository<Comment, String> {
    List<Comment> findByUserIdOrderByCreatedAtAsc(Long userId);

  List<Comment> findByItemIdAndItemTypeAndDeletedAtIsNullOrderByCreatedAtAsc(
      String itemId, String itemType);

  List<Comment> findByItemIdAndItemTypeAndDeletedAtIsNullOrderByCreatedAtDesc(
      String itemId, String itemType);

  List<Comment> findByParentCommentIdAndDeletedAtIsNullOrderByCreatedAtAsc(
      String parentCommentId);

  Optional<Comment> findByIdAndDeletedAtIsNull(String id);

  long countByItemIdAndItemTypeAndDeletedAtIsNull(String itemId, String itemType);
}
