package com.myvault.demo;

import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class DemoDataService {
  private final JdbcTemplate jdbc;

  public DemoDataService(JdbcTemplate jdbc) {
    this.jdbc = jdbc;
  }

  @Transactional
  public Map<String, Integer> seedIfEmpty(Long userId) {
    String[] tables = {"notes", "vault_items", "tasks", "bookmarks", "folders", "collections"};
    for (String table : tables) {
      Integer count = jdbc.queryForObject(
          "SELECT COUNT(*) FROM " + table + " WHERE user_id = ?",
          Integer.class, userId);
      if (count != null && count > 0) {
        throw new ResponseStatusException(HttpStatus.CONFLICT,
            "Demo data is only added to accounts with no existing content.");
      }
    }

    Map<String, Integer> created = new LinkedHashMap<>();
    java.sql.Timestamp now = java.sql.Timestamp.from(Instant.now());
    String[] notes = new String[10];
    for (int i = 0; i < 10; i++) {
      notes[i] = UUID.randomUUID().toString();
      jdbc.update(
          "INSERT INTO notes (id,user_id,title,content,is_favorite,is_deleted,created_at,updated_at,vault_id) "
              + "VALUES (?,?,?,?,FALSE,FALSE,?,?,NULL)",
          notes[i], userId, "Sample note " + (i + 1),
          "This is sample note " + (i + 1) + ". You can edit or remove it.",
          now, now);
    }
    created.put("notes", 10);

    for (String type : new String[] {"document", "photo", "video"}) {
      for (int i = 0; i < 10; i++) {
        String id = UUID.randomUUID().toString();
        jdbc.update(
            "INSERT INTO vault_items (id,user_id,item_type,title,file_name,mime_type,size_bytes,"
                + "is_favorite,is_deleted,created_at,updated_at,vault_id) "
                + "VALUES (?,?,?,?,?,NULL,0,FALSE,FALSE,?,?,NULL)",
            id, userId, type, "Sample " + type + " " + (i + 1),
            "sample-" + type + "-" + (i + 1), now, now);
      }
      created.put(type + "s", 10);
    }

    for (int i = 0; i < 10; i++) {
      jdbc.update(
          "INSERT INTO tasks (id,user_id,title,description,due_at,priority,completed,"
              + "linked_item_id,linked_item_type,created_at,updated_at,is_deleted) "
              + "VALUES (?,?,?,?,?,'normal',FALSE,?,'note',?,?,FALSE)",
          UUID.randomUUID().toString(), userId, "Sample task " + (i + 1),
          "A sample task linked to one of your sample notes.",
          java.sql.Timestamp.from(now.toInstant().plusSeconds((long) (i + 1) * 86400)),
          notes[i], now, now);
    }
    created.put("tasks", 10);

    for (int i = 0; i < 10; i++) {
      jdbc.update(
          "INSERT INTO bookmarks (id,user_id,title,url,description,is_favorite,created_at,vault_id) "
              + "VALUES (?,?,?,?,?,FALSE,?,NULL)",
          UUID.randomUUID().toString(), userId, "Sample bookmark " + (i + 1),
          "https://example.com/sample-" + (i + 1),
          "A sample saved link.", now);
      jdbc.update(
          "INSERT INTO comments (id,user_id,item_id,item_type,body,created_at,author_name,"
              + "vault_id,parent_comment_id,version,sync_status) VALUES (?,?,?,'note',?,?,"
              + "(SELECT full_name FROM users WHERE id = ?),NULL,NULL,1,'synced')",
          UUID.randomUUID().toString(), userId, notes[i],
          "Sample discussion for note " + (i + 1), now, userId);
    }
    created.put("bookmarks", 10);
    created.put("comments", 10);

    for (int i = 0; i < 10; i++) {
      jdbc.update(
          "INSERT INTO folders (id,user_id,name,parent_id,is_deleted,created_at,vault_id) "
              + "VALUES (?,?,?,NULL,FALSE,?,NULL)",
          UUID.randomUUID().toString(), userId, "Sample folder " + (i + 1), now);
      jdbc.update(
          "INSERT INTO collections (id,user_id,name,description,created_at,vault_id) "
              + "VALUES (?,?,?,?,?,NULL)",
          UUID.randomUUID().toString(), userId, "Sample collection " + (i + 1),
          "A sample collection for organizing saved items.", now);
    }
    created.put("folders", 10);
    created.put("collections", 10);
    return created;
  }
}
