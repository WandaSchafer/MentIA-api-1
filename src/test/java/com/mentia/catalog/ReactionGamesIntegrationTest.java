package com.mentia.catalog;

import static com.mentia.support.Contract.matchesContract;
import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.List;
import java.util.UUID;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.ResultActions;

import com.fasterxml.jackson.databind.JsonNode;
import com.mentia.catalog.dto.LevelDefinition;
import com.mentia.engine.PaceScaler;
import com.mentia.support.ApiClient;
import com.mentia.support.IntegrationTest;

/** E2-25: Frená justo y Tocá la luz, solo para el usuario común. */
class ReactionGamesIntegrationTest extends IntegrationTest {

    private static final List<String> GAMES = List.of("TIME_STOP", "TAP_LIGHT");

    @Autowired
    ApiClient api;

    @Autowired
    JdbcTemplate jdbc;

    @Autowired
    CatalogService catalogService;

    @Autowired
    ExerciseRepository exercises;

    /** Los tests que necesitan los juegos los encienden: la base es compartida, así que quedan como estaban. */
    @AfterEach
    void apagar() {
        jdbc.update("UPDATE exercises SET active = FALSE WHERE code IN ('TIME_STOP', 'TAP_LIGHT')");
    }

    @Test
    void entranApagadosConSusVariantes() {
        for (String code : GAMES) {
            assertThat(exercises.findByCode(code).orElseThrow().isActive()).as(code).isFalse();
            assertThat(catalogService.activeVariants(id(code), Audience.GENERAL)).as(code).hasSize(3);
        }
    }

    @Test
    void frenaJustoTapaElRelojYDespuesCambiaElObjetivo() {
        assertThat(level("TIME_STOP", 1).params()).containsEntry("hideClock", false).containsEntry("varied", false)
                .containsEntry("attempts", 5);
        assertThat(level("TIME_STOP", 6).params()).containsEntry("hideClock", true).containsEntry("varied", false)
                .containsEntry("visibleSeconds", 3);
        assertThat(level("TIME_STOP", 13).params()).containsEntry("hideClock", true).containsEntry("varied", true)
                .containsEntry("visibleSeconds", 2);
        assertThat(level("TIME_STOP", 1).targetResponseMs()).isNull();
    }

    @Test
    void elRitmoNoEstiraLosSegundosDeFrenaJusto() {
        LevelDefinition original = level("TIME_STOP", 6);
        assertThat(PaceScaler.apply(original, 2.0).params()).isEqualTo(original.params());
        assertThat(PaceScaler.apply(level("TAP_LIGHT", 1), 2.0).params()).containsEntry("litMs", 2400);
    }

    @Test
    void tocaLaLuzVaMasRapidoYDespuesAgrandaLaTabla() {
        assertThat(level("TAP_LIGHT", 1).params()).containsEntry("gridSize", 3).containsEntry("litMs", 1200)
                .containsEntry("doubleRatio", 0);
        assertThat(level("TAP_LIGHT", 12).params()).containsEntry("gridSize", 3).containsEntry("litMs", 700);
        assertThat(level("TAP_LIGHT", 13).params()).containsEntry("gridSize", 4);
        assertThat(level("TAP_LIGHT", 60).params()).containsEntry("litMs", 500);
        for (int l = 1; l <= 60; l++) {
            LevelDefinition level = level("TAP_LIGHT", l);
            assertThat(level.targetResponseMs()).as("nivel " + l)
                    .isLessThan(((Number) level.params().get("litMs")).intValue());
        }
    }

    @Test
    void elUsuarioComunLosJuegaCuandoSeDesbloquean() throws Exception {
        activate();
        ApiClient.User user = api.skipAssessment(api.newUser());
        create(user, "TIME_STOP").andExpect(status().isConflict());

        jdbc.update("UPDATE performance_profiles SET level = 4 WHERE user_id = ?", user.id());
        assertThat(listed(user)).containsAll(GAMES);
        JsonNode stop = api.json(create(user, "TIME_STOP").andExpect(status().isCreated())
                .andExpect(matchesContract()));
        assertThat(stop.at("/items/0/content/targetSeconds").asInt()).isEqualTo(7);
        JsonNode tap = api.json(create(user, "TAP_LIGHT").andExpect(status().isCreated()));
        assertThat(tap.at("/items/0/content/symbol").asText()).isNotBlank();
    }

    @Test
    void elSupervisadoNoLosVeAunqueLosHayaDesbloqueadoAntes() throws Exception {
        activate();
        ApiClient.User user = api.skipAssessment(api.newUser());
        jdbc.update("UPDATE performance_profiles SET level = 9 WHERE user_id = ?", user.id());
        assertThat(listed(user)).containsAll(GAMES);

        ApiClient.User supervised = supervised(user);
        assertThat(listed(supervised)).isNotEmpty().doesNotContainAnyElementsOf(GAMES);
        for (String code : GAMES) {
            create(supervised, code).andExpect(status().isNotFound());
            api.perform(supervised, post("/api/v1/unlocks/" + code + "/trial")).andExpect(status().isNotFound());
        }
        JsonNode mixed = api.json(api.perform(supervised, post("/api/v1/sessions")
                .contentType(MediaType.APPLICATION_JSON).content("{\"durationMinutes\": 15, \"category\": \"ATENCION\"}"))
                .andExpect(status().isCreated()));
        for (JsonNode item : mixed.get("items")) {
            assertThat(GAMES).doesNotContain(item.get("exerciseCode").asText());
        }
    }

    @Test
    void noEntranEnLaEvaluacionInicial() throws Exception {
        activate();
        JsonNode assessment = api.json(api.perform(api.newUser(), post("/api/v1/assessment/start"))
                .andExpect(status().isCreated()));
        for (JsonNode item : assessment.get("items")) {
            assertThat(GAMES).doesNotContain(item.get("exerciseCode").asText());
        }
    }

    private void activate() {
        jdbc.update("UPDATE exercises SET active = TRUE WHERE code IN ('TIME_STOP', 'TAP_LIGHT')");
    }

    private ApiClient.User supervised(ApiClient.User user) throws Exception {
        jdbc.update("UPDATE users SET role = 'SUPERVISED' WHERE id = ?", user.id());
        return new ApiClient.User(user.username(), user.id(), api.login(user.username()));
    }

    private List<String> listed(ApiClient.User user) throws Exception {
        JsonNode unlocks = api.json(api.perform(user, get("/api/v1/unlocks")).andExpect(status().isOk())
                .andExpect(matchesContract()));
        return unlocks.findValuesAsText("exerciseCode");
    }

    private UUID id(String code) {
        return exercises.findByCode(code).orElseThrow().getId();
    }

    private LevelDefinition level(String code, int level) {
        return catalogService.level(id(code), level);
    }

    private ResultActions create(ApiClient.User user, String code) throws Exception {
        return api.perform(user, post("/api/v1/sessions").contentType(MediaType.APPLICATION_JSON)
                .content("{\"durationMinutes\": 10, \"exerciseCode\": \"" + code + "\"}"));
    }
}
