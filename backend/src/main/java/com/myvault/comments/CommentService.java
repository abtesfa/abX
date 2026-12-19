package com.myvault.comments;

import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import com.myvault.user.UserRepository;

@Service
public class CommentService {
  private static final int MAX_LENGTH = 4000;

  private final CommentRepository comments;
  private final JdbcTemplate jdbc;
  private final UserRepository users;

  public CommentService(CommentRepository comments, JdbcTemplate jdbc, UserRepository users) {
    this.comments = comments;
    this.jdbc = jdbc;
    this.users = users;
  }

  @Transactional(readOnly = true)
  public List<Comment> list(Long userId, String itemId, String itemType,
      String vaultId, boolean newestFirst) {
    requireContentAccess(userId, itemId, itemType, vaultId);
    return newestFirst
        ? comments.findByItemIdAndItemTypeAndDeletedAtIsNullOrderByCreatedAtDesc(itemId, itemType)
        : comments.findByItemIdAndItemTypeAndDeletedAtIsNullOrderByCreatedAtAsc(itemId, itemType);
  }

  @Transactional(readOnly = true)
  public List<Comment> syncList(Long userId) {
    return comments.findByUserIdOrderByCreatedAtAsc(userId);
  }

  @Transactional
  public Comment create(Long userId, String id, String itemId, String itemType,
      String vaultId, String parentId, String body) {
    requireContentAccess(userId, itemId, itemType, vaultId);
    String cleanBody = validateBody(body);
    if (parentId != null) {
      Comment parent = comments.findByIdAndDeletedAtIsNull(parentId)
          .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
      if (!parent.getItemId().equals(itemId)
          || !parent.getItemType().equals(itemType)
          || !java.util.Objects.equals(parent.getVaultId(), vaultId)) {
        throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
            "Reply must belong to the same content discussion.");
      }
    }

    Comment comment = new Comment();
    comment.setId(id == null || id.isBlank() ? UUID.randomUUID().toString() : id);
    comment.setUserId(userId);
    comment.setAuthorName(users.findById(userId)
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED))
        .getFullName());
    comment.setItemId(itemId);
    comment.setItemType(itemType);
    comment.setVaultId(vaultId);
    comment.setParentCommentId(parentId);
    comment.setBody(cleanBody);
    comment.setCreatedAt(Instant.now());
    comment.setSyncStatus("synced");
    return comments.save(comment);
  }

  @Transactional
  public Comment sync(Long userId, String id, String itemId, String itemType,
      String vaultId, String parentId, String body, Instant createdAt,
      Instant updatedAt, Instant deletedAt, int version) {
    if (id == null || id.isBlank()) {
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Comment ID is required.");
    }
    requireContentAccessForSync(userId, itemId, itemType, vaultId);
    Comment comment = comments.findById(id).orElseGet(Comment::new);
    if (comment.getUserId() != null && !comment.getUserId().equals(userId)) {
      throw new ResponseStatusException(HttpStatus.FORBIDDEN);
    }
    if (parentId != null) {
      Comment parent = comments.findById(parentId)
          .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
      if (!parent.getItemId().equals(itemId)
          || !parent.getItemType().equals(itemType)
          || !java.util.Objects.equals(parent.getVaultId(), vaultId)) {
        throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
            "Reply must belong to the same content discussion.");
      }
    }

    comment.setId(id);
    comment.setUserId(userId);
    comment.setAuthorName(users.findById(userId)
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED))
        .getFullName());
    comment.setItemId(itemId);
    comment.setItemType(itemType);
    comment.setVaultId(vaultId);
    comment.setParentCommentId(parentId);
    comment.setBody(validateBody(body));
    comment.setCreatedAt(createdAt == null ? Instant.now() : createdAt);
    comment.setUpdatedAt(updatedAt);
    comment.setDeletedAt(deletedAt);
    comment.setVersion(Math.max(1, version));
    comment.setSyncStatus("synced");
    return comments.save(comment);
  }

  @Transactional
  public Comment update(Long userId, String id, String body) {
    Comment comment = ownedComment(userId, id);
    comment.setBody(validateBody(body));
    comment.setUpdatedAt(Instant.now());
    comment.setSyncStatus("synced");
    comment.setVersion(comment.getVersion() + 1);
    return comments.save(comment);
  }

  @Transactional
  public void delete(Long userId, String id) {
    Comment comment = ownedComment(userId, id);
    deleteTree(comment, Instant.now());
  }

  @Transactional(readOnly = true)
  public List<Comment> replies(Long userId, String id) {
    Comment parent = comments.findByIdAndDeletedAtIsNull(id)
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
    requireContentAccess(userId, parent.getItemId(), parent.getItemType(), parent.getVaultId());
    return comments.findByParentCommentIdAndDeletedAtIsNullOrderByCreatedAtAsc(id);
  }

  @Transactional(readOnly = true)
  public Comment repliesParent(Long userId, String id) {
    Comment parent = comments.findByIdAndDeletedAtIsNull(id)
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
    requireContentAccess(userId, parent.getItemId(), parent.getItemType(), parent.getVaultId());
    return parent;
  }

  @Transactional(readOnly = true)
  public long count(Long userId, String itemId, String itemType, String vaultId) {
    requireContentAccess(userId, itemId, itemType, vaultId);
    return comments.countByItemIdAndItemTypeAndDeletedAtIsNull(itemId, itemType);
  }

  private void deleteTree(Comment comment, Instant deletedAt) {
    for (Comment reply : comments.findByParentCommentIdAndDeletedAtIsNullOrderByCreatedAtAsc(
        comment.getId())) {
      deleteTree(reply, deletedAt);
    }
    comment.setDeletedAt(deletedAt);
    comment.setUpdatedAt(deletedAt);
    comment.setSyncStatus("synced");
    comment.setVersion(comment.getVersion() + 1);
    comments.save(comment);
  }

  private Comment ownedComment(Long userId, String id) {
    Comment comment = comments.findByIdAndDeletedAtIsNull(id)
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
    if (!comment.getUserId().equals(userId)) {
      throw new ResponseStatusException(HttpStatus.FORBIDDEN,
          "Only the comment author may change this comment.");
    }
    requireContentAccess(userId, comment.getItemId(), comment.getItemType(), comment.getVaultId());
    return comment;
  }

  private void requireContentAccess(Long userId, String itemId, String itemType,
      String vaultId) {
    boolean supported = switch (itemType) {
      case "note" -> true;
      case "document", "photo", "video" -> true;
      case "bookmark" -> true;
      default -> false;
    };

    if (vaultId == null) {
      boolean owned = switch (itemType) {
        case "note" -> ownedRow("SELECT COUNT(*) FROM notes WHERE id = ? AND user_id = ? AND is_deleted = FALSE",
            itemId, userId);
        case "document", "photo", "video" -> ownedFile(userId, itemId, itemType);
        case "bookmark" -> ownedRow("SELECT COUNT(*) FROM bookmarks WHERE id = ? AND user_id = ?",
            itemId, userId);
        default -> false;
      };
      if (!supported || !owned) throw new ResponseStatusException(HttpStatus.NOT_FOUND);
      return;
    }

    if (!supported || !hasVaultAccess(userId, vaultId)
        || !contentInVault(itemId, itemType, vaultId)) {
      throw new ResponseStatusException(HttpStatus.NOT_FOUND);
    }
  }

  private void requireContentAccessForSync(Long userId, String itemId,
      String itemType, String vaultId) {
    boolean supported = switch (itemType) {
      case "note", "document", "photo", "video", "bookmark" -> true;
      default -> false;
    };

    if (!supported) {
      throw new ResponseStatusException(HttpStatus.NOT_FOUND);
    }

    if (vaultId == null) {
      boolean owned = switch (itemType) {
        case "note" -> ownedRow(
            "SELECT COUNT(*) FROM notes WHERE id = ? AND user_id = ?",
            itemId, userId);
        case "document", "photo", "video" ->
            jdbc.queryForObject(
                "SELECT COUNT(*) FROM vault_items "
                    + "WHERE id = ? AND user_id = ? AND item_type = ?",
                Integer.class, itemId, userId, itemType) > 0;
        case "bookmark" -> ownedRow(
            "SELECT COUNT(*) FROM bookmarks WHERE id = ? AND user_id = ?",
            itemId, userId);
        default -> false;
      };

      if (!owned) {
        throw new ResponseStatusException(HttpStatus.NOT_FOUND);
      }
      return;
    }

    if (!hasVaultAccess(userId, vaultId)
        || !contentInVault(itemId, itemType, vaultId)) {
      throw new ResponseStatusException(HttpStatus.NOT_FOUND);
    }
  }
  private boolean ownedFile(Long userId, String itemId, String itemType) {
    return jdbc.queryForObject(
        "SELECT COUNT(*) FROM vault_items WHERE id = ? AND user_id = ? "
            + "AND item_type = ? AND is_deleted = FALSE",
        Integer.class, itemId, userId, itemType) > 0;
  }

  private boolean ownedRow(String sql, String itemId, Long userId) {
    return jdbc.queryForObject(sql, Integer.class, itemId, userId) > 0;
  }

  private boolean hasVaultAccess(Long userId, String vaultId) {
    return jdbc.queryForObject(
        "SELECT COUNT(*) FROM vaults v LEFT JOIN vault_members m "
            + "ON m.vault_id = v.id AND m.user_id = ? AND m.status = 'active' "
            + "WHERE v.id = ? AND (v.owner_user_id = ? OR m.user_id IS NOT NULL)",
        Integer.class, userId, vaultId, userId) > 0;
  }

  private boolean contentInVault(String itemId, String itemType, String vaultId) {
    String table = switch (itemType) {
      case "note" -> "notes";
      case "document", "photo", "video" -> "vault_items";
      default -> "bookmarks";
    };
    return jdbc.queryForObject(
        "SELECT COUNT(*) FROM " + table + " WHERE id = ? AND vault_id = ?",
        Integer.class, itemId, vaultId) > 0;
  }

  private String validateBody(String body) {
    if (body == null || body.isBlank()) {
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Comment text is required.");
    }
    String clean = body.trim();
    if (clean.length() > MAX_LENGTH) {
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
          "Comments must be 4000 characters or fewer.");
    }
    return clean;
  }
}
