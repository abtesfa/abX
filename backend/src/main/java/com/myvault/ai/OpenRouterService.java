
package com.myvault.ai;

import java.time.Duration;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Service;
import org.springframework.web.client.HttpStatusCodeException;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

@Service
public class OpenRouterService {

    private static final Logger log =
            LoggerFactory.getLogger(OpenRouterService.class);

    private final RestClient restClient;
    private final String model;
    private final boolean configured;

    public OpenRouterService(
            @Value("${openrouter.api-key:}") String apiKey,
            @Value("${openrouter.base-url:https://openrouter.ai/api/v1}") String baseUrl,
            @Value("${openrouter.model:}") String model,
            @Value("${openrouter.timeout-seconds:60}") long timeoutSeconds) {

        this.model = model == null ? "" : model.trim();

        String safeApiKey = apiKey == null ? "" : apiKey.trim();
        String safeBaseUrl = baseUrl == null ? "" : baseUrl.trim();

        this.configured = !safeApiKey.isBlank()
                && !safeBaseUrl.isBlank()
                && !this.model.isBlank();

        if (timeoutSeconds <= 0) {
            throw new IllegalArgumentException(
                    "OpenRouter timeout must be greater than zero."
            );
        }

        SimpleClientHttpRequestFactory factory =
                new SimpleClientHttpRequestFactory();

        factory.setConnectTimeout(Duration.ofSeconds(timeoutSeconds));
        factory.setReadTimeout(Duration.ofSeconds(timeoutSeconds));

        RestClient.Builder builder = RestClient.builder()
                .baseUrl(safeBaseUrl)
                .requestFactory(factory)
                .defaultHeader(
                        HttpHeaders.CONTENT_TYPE,
                        MediaType.APPLICATION_JSON_VALUE
                )
                .defaultHeader(
                        HttpHeaders.ACCEPT,
                        MediaType.APPLICATION_JSON_VALUE
                );

        if (!safeApiKey.isBlank()) {
            builder.defaultHeader(
                    HttpHeaders.AUTHORIZATION,
                    "Bearer " + safeApiKey
            );
        }

        this.restClient = builder.build();
    }

    public String chat(
            String message,
            String mode,
            List<AiController.ChatMessage> history) {

        if (!configured) {
            throw new IllegalStateException(
                    "The AI provider is not configured. "
                    + "Check OPENROUTER_API_KEY and the OpenRouter settings."
            );
        }

        if (message == null || message.isBlank()) {
            throw new IllegalArgumentException(
                    "Message cannot be empty."
            );
        }

        if (message.length() > 10000) {
            throw new IllegalArgumentException(
                    "Message cannot exceed 10000 characters."
            );
        }

        if (history != null && history.size() > 40) {
            throw new IllegalArgumentException(
                    "Too many history messages. Maximum is 40."
            );
        }

        String selectedMode = normalizeMode(mode);

        List<Map<String, String>> messages = new ArrayList<>();

        messages.add(Map.of(
                "role", "system",
                "content", getSystemPrompt(selectedMode)
        ));

        if (history != null) {
            for (AiController.ChatMessage item : history) {
                if (item == null) {
                    continue;
                }

                String role = item.role();
                String content = item.content();

                if (!"user".equals(role) && !"assistant".equals(role)) {
                    throw new IllegalArgumentException(
                            "Invalid conversation history role."
                    );
                }

                if (content == null || content.isBlank()) {
                    continue;
                }

                if (content.length() > 10000) {
                    throw new IllegalArgumentException(
                            "A history message is too long."
                    );
                }

                messages.add(Map.of(
                        "role", role,
                        "content", content
                ));
            }
        }

        // Always add the current message exactly once.
        messages.add(Map.of(
                "role", "user",
                "content", message
        ));

        Map<String, Object> request = new HashMap<>();
        request.put("model", model);
        request.put("messages", messages);

        try {
            Map<?, ?> response = restClient.post()
                    .uri("/chat/completions")
                    .body(request)
                    .retrieve()
                    .body(Map.class);

            if (response == null
                    || !(response.get("choices") instanceof List<?> choices)
                    || choices.isEmpty()) {

                throw new IllegalStateException(
                        "OpenRouter returned an empty response."
                );
            }

            Object firstChoice = choices.get(0);

            if (!(firstChoice instanceof Map<?, ?> choice)) {
                throw new IllegalStateException(
                        "Unexpected OpenRouter response format."
                );
            }

            Object messageObject = choice.get("message");

            if (!(messageObject instanceof Map<?, ?> responseMessage)) {
                throw new IllegalStateException(
                        "OpenRouter response did not contain a message."
                );
            }

            Object content = responseMessage.get("content");

            if (!(content instanceof String answer) || answer.isBlank()) {
                throw new IllegalStateException(
                        "OpenRouter returned an empty answer."
                );
            }

            return answer;

        } catch (HttpStatusCodeException exception) {
            // Log the HTTP status, but do not expose provider response
            // details or credentials to the Flutter client.
            log.error(
                    "OpenRouter returned HTTP status {}",
                    exception.getStatusCode()
            );

            throw new IllegalStateException(
                    "The AI provider rejected the request. "
                    + "Check the API key, model, credits, and rate limits.",
                    exception
            );

        } catch (ResourceAccessException exception) {
            log.error("Could not connect to OpenRouter: {}", exception.getMessage());

            throw new IllegalStateException(
                    "Could not connect to the AI provider. "
                    + "Check the internet connection or timeout.",
                    exception
            );

        } catch (RestClientException exception) {
            log.error("OpenRouter request failed: {}", exception.getMessage());

            throw new IllegalStateException(
                    "Unable to communicate with the AI provider.",
                    exception
            );
        }
    }

    private String normalizeMode(String mode) {
        if (mode == null || mode.isBlank()) {
            return "conversation";
        }

        return switch (mode.trim()) {
            case "conversation", "study_help", "project_ideas" -> mode.trim();
            default -> throw new IllegalArgumentException(
                    "Invalid AI mode."
            );
        };
    }

    private String getSystemPrompt(String mode) {
        return switch (mode) {
            case "study_help" -> """
                    You are the ABX Study Assistant.

                    Help users understand academic subjects clearly.
                    Explain difficult topics using simple language.
                    Use examples when they make an explanation easier.
                    Break complicated topics into smaller steps.
                    Help users prepare for exams, create study plans,
                    and practice with questions.

                    Be accurate, patient, encouraging, and organized.
                    Do not invent facts when you are unsure.
                    """;

            case "project_ideas" -> """
                    You are the ABX Project Ideas Assistant.

                    Help users develop practical software and project ideas.
                    Suggest useful features, explain possible architectures,
                    identify development steps, and help plan implementation.

                    Keep suggestions realistic and clearly organized.
                    Consider the user's existing technology choices when known.
                    Do not claim that code has been tested unless it has.
                    """;

            default -> """
                    You are the ABX AI Assistant.

                    Help users with questions, explanations, writing,
                    planning, productivity, and technical problems.

                    Use clear, friendly, simple language.
                    Give practical steps when appropriate.
                    Keep answers organized and relevant to the question.
                    If you are unsure about something, say so honestly.
                    """;
        };
    }
}
