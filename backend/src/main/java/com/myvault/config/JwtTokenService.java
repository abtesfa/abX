package com.myvault.config;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.io.Decoders;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import javax.crypto.SecretKey;
import java.time.Instant;
import java.util.Date;

@Service
public class JwtTokenService {
  @Value("${app.jwt.secret:}")
  private String encodedSecret;

  public String issue(Long userId) {
    Instant now = Instant.now();
    return Jwts.builder()
        .subject(userId.toString())
        .issuedAt(Date.from(now))
        .expiration(Date.from(now.plusSeconds(12 * 60 * 60)))
        .signWith(signingKey())
        .compact();
  }

  public Long subject(String token) {
    Claims claims = Jwts.parser()
        .verifyWith(signingKey())
        .build()
        .parseSignedClaims(token)
        .getPayload();
    return Long.valueOf(claims.getSubject());
  }

  private SecretKey signingKey() {
    if (encodedSecret == null || encodedSecret.isBlank()) {
      throw new IllegalStateException(
          "Configure APP_JWT_SECRET with a base64-encoded key of at least 32 bytes.");
    }
    byte[] key = Decoders.BASE64.decode(encodedSecret);
    if (key.length < 32) {
      throw new IllegalStateException(
          "APP_JWT_SECRET must decode to at least 32 bytes.");
    }
    return Keys.hmacShaKeyFor(key);
  }
}
