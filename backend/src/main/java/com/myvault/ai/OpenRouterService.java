
package com.myvault.ai;

import java.time.Duration;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

@Service
public class OpenRouterService {

    private final RestClient restClient;
    private final String model;
    private final boolean configured;

    public OpenRouterService(
            @Value("${openrouter.api-key}") String apiKey,
            @Value("${openrouter.base-url}") String baseUrl,
            @Value("${openrouter.model}") String model,
            @Value("${openrouter.timeout-seconds:60}") long timeoutSeconds) {

        this.model = model;
        this.configured = apiKey != null && !apiKey.isBlank();

        SimpleClientHttpRequestFactory factory =
                new SimpleClientHttpRequestFactory();

        factory.setConnectTimeout(Duration.ofSeconds(timeoutSeconds));
        factory.setReadTimeout(Duration.ofSeconds(timeoutSeconds));

        RestClient.Builder builder = RestClient.builder()
                .baseUrl(baseUrl)
                .requestFactory(factory)
                .defaultHeader(
                        HttpHeaders.CONTENT_TYPE,
                        MediaType.APPLICATION_JSON_VALUE
                );
        if (configured) {
            builder.defaultHeader(
                    HttpHeaders.AUTHORIZATION,
                    "Bearer " + apiKey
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
                    "The AI provider is not configured. Set OPENROUTER_API_KEY on the backend."
            );
        }
        if (message == null || message.isBlank()) {
            throw new IllegalArgumentException(
                    "Message cannot be empty."
            );
        }

        String selectedMode = normalizeMode(mode);

        List<Map<String, String>> messages = new ArrayList<>();

        messages.add(Map.of(
                "role", "system",
                "content", getSystemPrompt(selectedMode)
        ));

        if (history != null && !history.isEmpty()) {
            for (AiController.ChatMessage item : history) {
                if (item == null || item.content() == null
                        || item.content().isBlank()) {
                    continue;
                }

                String role = item.role();

                if (!"user".equals(role) && !"assistant".equals(role)) {
                    continue;
                }

                messages.add(Map.of(
                        "role", role,
                        "content", item.content()
                ));
            }
        } else {
            messages.add(Map.of(
                    "role", "user",
                    "content", message
            ));
        }

        Map<String, Object> request = Map.of(
                "model", model,
                "messages", messages
        );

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

        } catch (RestClientException exception) {
            throw new IllegalStateException(
                    "Unable to communicate with OpenRouter.",
                    exception
            );
        }
    }

    private String normalizeMode(String mode) {
        if (mode == null || mode.isBlank()) {
            return "conversation";
        }

        return switch (mode) {
            case "conversation", "study_help", "project_ideas" -> mode;
            default -> throw new IllegalArgumentException(
                    "Invalid AI mode."
            );
        };
    }

    private String getSystemPrompt(String mode) {
        return switch (mode) {

            case "study_help" -> """
                    You are the ABX Study Assistant.

                    Your role is to help users learn and understand topics.

                    Instructions:
                    - Explain difficult topics in simple language.
                    - Use clear examples.
                    - Break complex subjects into smaller steps.
                    - Provide practice questions when useful.
                    - Help users prepare for exams and assignments.
                    - Encourage understanding rather than simply giving answers.
                    - Use headings and lists when they improve readability.
                    """;

            case "project_ideas" -> """
                    You are the ABX Project Ideas Assistant.

                    Your role is to help users brainstorm, plan, and develop projects.

                    Instructions:
                    - Suggest practical and creative project ideas.
                    - Explain the purpose and value of each idea.
                    - Recommend suitable technologies when relevant.
                    - Break projects into manageable development stages.
                    - Suggest features, architecture, and improvements.
                    - Ask for clarification when essential project details are missing.
                    - Keep recommendations realistic and actionable.
                    """;

            default -> """
                    You are the ABX AI Assistant.

                    Help users with their notes, tasks, links, documents,
                    productivity, programming, learning, and general questions.

                    Instructions:
                    - Be helpful, clear, and accurate.
                    - Explain technical topics in understandable language.
                    - Use examples where useful.
                    - Organize longer answers with headings and lists.
                    - Do not claim to have accessed private vault data unless
                      that data has actually been provided in the conversation.
                    """;
        };
    }
}
