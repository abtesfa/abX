
package com.myvault.auth;

import com.myvault.user.User;
import com.myvault.user.UserRepository;
import com.myvault.user.UserIdGenerator;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.util.HexFormat;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class PasswordResetService {
  private static final Logger log =
      LoggerFactory.getLogger(PasswordResetService.class);

  private static final SecureRandom RANDOM = new SecureRandom();

  private final JdbcTemplate jdbc;
  private final UserIdGenerator idGenerator;
  private final UserRepository users;
  private final PasswordEncoder passwords;
  private final RestClient resendClient;
  private final String sender;
  private final String resendApiKey;

  public PasswordResetService(
      JdbcTemplate jdbc,
      UserIdGenerator idGenerator,
      UserRepository users,
      PasswordEncoder passwords,
      RestClient.Builder restClientBuilder,
      @Value("${app.password-reset.sender:}") String sender,
      @Value("${app.password-reset.resend-api-key:}") String resendApiKey
  ) {
    this.jdbc = jdbc;
    this.idGenerator = idGenerator;
    this.users = users;
    this.passwords = passwords;
    this.sender = sender;
    this.resendApiKey = resendApiKey;
    this.resendClient = restClientBuilder
        .baseUrl("https://api.resend.com")
        .build();
  }

  public void requestCode(String email) {
    if (sender == null || sender.isBlank()
        || resendApiKey == null || resendApiKey.isBlank()) {
      throw new ResponseStatusException(
          HttpStatus.SERVICE_UNAVAILABLE,
          "Password reset email is not configured on the server.");
    }

    jdbc.update(
        "DELETE FROM password_reset_tokens "
            + "WHERE expires_at < CURRENT_TIMESTAMP "
            + "OR (used_at IS NOT NULL AND created_at < "
            + "DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 1 DAY))");

    if (email == null || email.isBlank()) {
      return;
    }

    users.findByEmail(email.trim().toLowerCase()).ifPresent(user -> {

      Integer recentlySent = jdbc.queryForObject(
          "SELECT COUNT(*) FROM password_reset_tokens "
              + "WHERE user_id = ? AND created_at > "
              + "DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 60 SECOND)",
          Integer.class,
          user.getId());

      if (recentlySent != null && recentlySent > 0) {
        return;
      }

      String code = String.format(
          "%08d", RANDOM.nextInt(100_000_000));

      String tokenHash = hash(code);

      jdbc.update(
          "UPDATE password_reset_tokens SET used_at = CURRENT_TIMESTAMP "
              + "WHERE user_id = ? AND used_at IS NULL",
          user.getId());

      Long resetTokenId = idGenerator.generate();

      jdbc.update(
          "INSERT INTO password_reset_tokens "
              + "(id, user_id, token_hash, expires_at, created_at) "
              + "VALUES (?, ?, ?, DATE_ADD(CURRENT_TIMESTAMP, INTERVAL 15 MINUTE), "
              + "CURRENT_TIMESTAMP)",
          resetTokenId,
          user.getId(),
          tokenHash);

      String messageText =
          "Hello " + user.getFullName() + ",\n\n"
              + "Your abX password reset code is: " + code + "\n\n"
              + "The code expires in 15 minutes. If you did not request "
              + "this change, you can ignore this email.\n\n"
              + "abX Support";

      try {
        resendClient.post()
            .uri("/emails")
            .header("Authorization", "Bearer " + resendApiKey)
            .body(Map.of(
                "from", sender,
                "to", List.of(user.getEmail()),
                "subject", "Your abX password reset code",
                "text", messageText))
            .retrieve()
            .toBodilessEntity();

        log.info(
            "Password reset email accepted by Resend for user ID {}.",
            user.getId());

      } catch (RestClientException exception) {
        jdbc.update(
            "UPDATE password_reset_tokens SET used_at = CURRENT_TIMESTAMP "
                + "WHERE user_id = ? AND token_hash = ? AND used_at IS NULL",
            user.getId(),
            tokenHash);

        log.error(
            "Unable to send a password reset email for user ID {}.",
            user.getId(),
            exception);
      }
    });
  }

  @Transactional(noRollbackFor = ResponseStatusException.class)
  public void resetPassword(
      String email,
      String code,
      String newPassword
  ) {
    if (email == null || email.isBlank()
        || code == null || code.isBlank()
        || newPassword == null || newPassword.length() < 8) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST,
          "Enter your email, reset code, and a password of at least 8 characters.");
    }

    User user = users.findByEmail(email.trim().toLowerCase())
        .orElseThrow(() -> new ResponseStatusException(
            HttpStatus.BAD_REQUEST,
            "The reset code is invalid or expired."));

    var activeTokens = jdbc.queryForList(
        "SELECT id, token_hash, attempt_count FROM password_reset_tokens "
            + "WHERE user_id = ? AND used_at IS NULL "
            + "AND expires_at > CURRENT_TIMESTAMP "
            + "ORDER BY created_at DESC LIMIT 1",
        user.getId());

    if (activeTokens.isEmpty()) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST,
          "The reset code is invalid or expired.");
    }

    Map<String, Object> token = activeTokens.get(0);

    Long tokenId = ((Number) token.get("id")).longValue();
    int attempts = ((Number) token.get("attempt_count")).intValue();

    if (attempts >= 5) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST,
          "Too many incorrect attempts. Request a new reset code.");
    }

    String expectedHash = token.get("token_hash").toString();
    String suppliedHash = hash(code.trim());

    boolean matches = MessageDigest.isEqual(
        expectedHash.getBytes(StandardCharsets.US_ASCII),
        suppliedHash.getBytes(StandardCharsets.US_ASCII));

    if (!matches) {
      jdbc.update(
          "UPDATE password_reset_tokens "
              + "SET attempt_count = attempt_count + 1 WHERE id = ?",
          tokenId);

      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST,
          "The reset code is invalid or expired.");
    }

    user.setPasswordHash(passwords.encode(newPassword));
    users.save(user);

    jdbc.update(
        "UPDATE password_reset_tokens SET used_at = CURRENT_TIMESTAMP "
            + "WHERE user_id = ? AND used_at IS NULL",
        user.getId());
  }

  private String hash(String value) {
    try {
      byte[] digest = MessageDigest.getInstance("SHA-256")
          .digest(value.getBytes(StandardCharsets.UTF_8));

      return HexFormat.of().formatHex(digest);

    } catch (Exception exception) {
      throw new IllegalStateException(
          "SHA-256 is unavailable.", exception);
    }
  }
}
