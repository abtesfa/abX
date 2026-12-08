package com.myvault.reading;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.core.Authentication;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/reading-sessions")
public class ReadingSessionController {
  private final JdbcTemplate jdbc;

  public ReadingSessionController(JdbcTemplate jdbc) {
    this.jdbc = jdbc;
  }

  @GetMapping("/sync")
  public List<Map<String, Object>> syncList(Authentication authentication) {
    return jdbc.queryForList(
        "SELECT id, task_id AS taskId, linked_item_id AS linkedItemId, "
            + "linked_item_type AS linkedItemType, started_at AS startedAt, "
            + "ended_at AS endedAt, duration_seconds AS durationSeconds, "
            + "status, created_at AS createdAt, updated_at AS updatedAt "
            + "FROM reading_sessions WHERE user_id = ? "
            + "ORDER BY started_at DESC",
        userId(authentication));
  }

  public record ReadingSessionSync(
      String id,
      String taskId,
      String linkedItemId,
      String linkedItemType,
      String startedAt,
      String endedAt,
      int durationSeconds,
      String status
  ) {}

  @PostMapping("/sync")
  @Transactional
  public Map<String, Object> sync(
      Authentication authentication,
      @RequestBody ReadingSessionSync request
  ) {
    Long userId = userId(authentication);
    if (request == null || request.id() == null || request.id().isBlank()
        || request.startedAt() == null || request.startedAt().isBlank()) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST,
          "Reading session ID and start time are required.");
    }

    String taskId = request.taskId() == null || request.taskId().isBlank()
        ? null : request.taskId().trim();
    String linkedItemId = request.linkedItemId() == null
            || request.linkedItemId().isBlank()
        ? null : request.linkedItemId().trim();
    String linkedItemType = request.linkedItemType() == null
            || request.linkedItemType().isBlank()
        ? null : request.linkedItemType().trim();

    if (taskId == null && linkedItemId == null) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST,
          "A reading session must be linked to a task or a content item.");
    }

    if (taskId != null) {
      Integer taskExists = jdbc.queryForObject(
          "SELECT COUNT(*) FROM tasks WHERE id = ? AND user_id = ?",
          Integer.class,
          taskId,
          userId);
      if (taskExists == null || taskExists == 0) {
        throw new ResponseStatusException(
            HttpStatus.BAD_REQUEST,
            "The reading session task does not belong to this account.");
      }
    }

    Timestamp startedAt = timestamp(request.startedAt());
    Timestamp endedAt = timestamp(request.endedAt());
    if (startedAt == null) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "The reading session start time is invalid.");
    }

    String status = request.status() == null ? "running" : request.status();
    if (!List.of("running", "paused", "completed").contains(status)) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "Unsupported reading session status.");
    }

    Integer owned = jdbc.queryForObject(
        "SELECT COUNT(*) FROM reading_sessions WHERE id = ? AND user_id = ?",
        Integer.class,
        request.id(),
        userId);
    if (owned != null && owned > 0) {
      jdbc.update(
          "UPDATE reading_sessions SET task_id = ?, linked_item_id = ?, "
              + "linked_item_type = ?, started_at = ?, ended_at = ?, "
              + "duration_seconds = ?, status = ?, updated_at = CURRENT_TIMESTAMP "
              + "WHERE id = ? AND user_id = ?",
          taskId,
          linkedItemId,
          linkedItemType,
          startedAt,
          endedAt,
          Math.max(0, request.durationSeconds()),
          status,
          request.id(),
          userId);
    } else {
      Integer exists = jdbc.queryForObject(
          "SELECT COUNT(*) FROM reading_sessions WHERE id = ?",
          Integer.class,
          request.id());
      if (exists != null && exists > 0) {
        throw new ResponseStatusException(
            HttpStatus.FORBIDDEN, "You do not own this reading session.");
      }
      jdbc.update(
          "INSERT INTO reading_sessions "
              + "(id, user_id, task_id, linked_item_id, linked_item_type, "
              + "started_at, ended_at, duration_seconds, status) "
              + "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
          request.id(),
          userId,
          taskId,
          linkedItemId,
          linkedItemType,
          startedAt,
          endedAt,
          Math.max(0, request.durationSeconds()),
          status);
    }

    return jdbc.queryForMap(
        "SELECT id, task_id AS taskId, linked_item_id AS linkedItemId, "
            + "linked_item_type AS linkedItemType, started_at AS startedAt, "
            + "ended_at AS endedAt, duration_seconds AS durationSeconds, "
            + "status, created_at AS createdAt, updated_at AS updatedAt "
            + "FROM reading_sessions WHERE id = ? AND user_id = ?",
        request.id(), userId);
  }

  private Long userId(Authentication authentication) {
    return Long.valueOf(authentication.getName());
  }

  private Timestamp timestamp(String value) {
    if (value == null || value.isBlank()) return null;
    try {
      return Timestamp.from(Instant.parse(value));
    } catch (RuntimeException exception) {
      try {
        return Timestamp.valueOf(value.replace('T', ' ').replace("Z", ""));
      } catch (RuntimeException invalid) {
        return null;
      }
    }
  }
}
