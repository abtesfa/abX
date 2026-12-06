
package com.myvault.ai;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/ai")
public class AiController {

    private final OpenRouterService openRouterService;

    public AiController(OpenRouterService openRouterService) {
        this.openRouterService = openRouterService;
    }

    public record ChatMessage(
            @NotBlank(message = "Message content cannot be empty")
            @Size(max = 10000, message = "Message is too long")
            String role,

            @NotBlank(message = "Message content cannot be empty")
            @Size(max = 10000, message = "Message is too long")
            String content
    ) {}

    public record ChatRequest(
            @NotBlank(message = "Message cannot be empty")
            @Size(max = 10000, message = "Message cannot exceed 10000 characters")
            String message,

            String mode,

            @Size(max = 40, message = "Too many history messages")
            List<@Valid ChatMessage> history
    ) {}

    @PostMapping("/chat")
    public ResponseEntity<?> chat(
            @Valid @RequestBody ChatRequest request) {

        try {
            String answer = openRouterService.chat(
                    request.message(),
                    request.mode(),
                    request.history()
            );

            return ResponseEntity.ok(
                    Map.of(
                            "success", true,
                            "answer", answer
                    )
            );

        } catch (IllegalArgumentException exception) {
            return ResponseEntity.badRequest().body(
                    Map.of(
                            "success", false,
                            "message", exception.getMessage()
                    )
            );

        } catch (Exception exception) {
            return ResponseEntity.status(HttpStatus.BAD_GATEWAY).body(
                    Map.of(
                            "success", false,
                            "message", "The AI service is temporarily unavailable."
                    )
            );
        }
    }
}
