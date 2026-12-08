package com.myvault.reminders;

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
@RequestMapping("/api/reminders")
public class ReminderController {
  private final JdbcTemplate jdbc;

  public ReminderController(JdbcTemplate jdbc) {
    this.jdbc = jdbc;
  }

  @GetMapping("/sync")
  public List<Map<String, Object>> syncList(Authentication authentication) {
    return jdbc.queryForList(
        "SELECT r.id, r.task_id AS taskId, r.scheduled_at AS scheduledAt, "
            + "r.enabled, r.created_at AS createdAt "
            + "FROM reminders r WHERE r.user_id = ? "
            + "ORDER BY r.created_at DESC",
        userId(authentication));
  }

  public record ReminderSync(
      String id,
      String taskId,
      String scheduledAt,
      boolean enabled
  ) {}

  @PostMapping("/sync")
  @Transactional
  public Map<String, Object> sync(
      Authentication authentication,
      @RequestBody ReminderSync request
  ) {
    Long userId = userId(authentication);
    if (request == null || request.id() == null || request.id().isBlank()
        || request.taskId() == null || request.taskId().isBlank()
        || request.scheduledAt() == null || request.scheduledAt().isBlank()) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "Reminder ID, task ID, and schedule are required.");
    }

    Integer taskExists = jdbc.queryForObject(
        "SELECT COUNT(*) FROM tasks WHERE id = ? AND user_id = ?",
        Integer.class,
        request.taskId(),
        userId);
    if (taskExists == null || taskExists == 0) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "The reminder task does not belong to this account.");
    }

    Timestamp scheduledAt;
    try {
      scheduledAt = Timestamp.from(Instant.parse(request.scheduledAt()));
    } catch (RuntimeException exception) {
      try {
        scheduledAt = Timestamp.valueOf(
            request.scheduledAt().replace('T', ' ').replace("Z", ""));
      } catch (RuntimeException invalid) {
        throw new ResponseStatusException(
            HttpStatus.BAD_REQUEST, "The reminder schedule is invalid.");
      }
    }

    Integer owned = jdbc.queryForObject(
        "SELECT COUNT(*) FROM reminders WHERE id = ? AND user_id = ?",
        Integer.class,
        request.id(),
        userId);
    if (owned != null && owned > 0) {
      jdbc.update(
          "UPDATE reminders SET task_id = ?, scheduled_at = ?, enabled = ? "
              + "WHERE id = ? AND user_id = ?",
          request.taskId(),
          scheduledAt,
          request.enabled(),
          request.id(),
          userId);
    } else {
      Integer exists = jdbc.queryForObject(
          "SELECT COUNT(*) FROM reminders WHERE id = ?",
          Integer.class,
          request.id());
      if (exists != null && exists > 0) {
        throw new ResponseStatusException(
            HttpStatus.FORBIDDEN, "You do not own this reminder.");
      }
      jdbc.update(
          "INSERT INTO reminders (id, user_id, task_id, scheduled_at, enabled) "
              + "VALUES (?, ?, ?, ?, ?)",
          request.id(),
          userId,
          request.taskId(),
          scheduledAt,
          request.enabled());
    }

    return jdbc.queryForMap(
        "SELECT id, task_id AS taskId, scheduled_at AS scheduledAt, "
            + "enabled, created_at AS createdAt "
            + "FROM reminders WHERE id = ? AND user_id = ?",
        request.id(), userId);
  }

  private Long userId(Authentication authentication) {
    return Long.valueOf(authentication.getName());
  }
}
