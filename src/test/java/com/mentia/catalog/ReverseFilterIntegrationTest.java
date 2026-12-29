package com.mentia.catalog;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import com.mentia.support.IntegrationTest;

/** E2-27: Secuencia Inversa con Filtro, con la escala de cada público. */
class ReverseFilterIntegrationTest extends IntegrationTest {

    @Autowired
    CatalogService catalogService;

    @Autowired
    ExerciseRepository exercises;

    private UUID game() {
        return exercises.findByCode("REVERSE_SEQUENCE").orElseThrow().getId();
    }

    @Test
    void elUsuarioComunPasaDeLaGrillaAlFiltroDeColor() {
        assertThat(catalogService.level(game(), 1, Audience.GENERAL).params()).containsEntry("mode", "grid")
                .containsEntry("gridSize", 3).containsEntry("sequenceLength", 4)
                .containsEntry("distractorQuestion", false).containsEntry("colored", false)
                .containsEntry("ignoreCount", 0);
        assertThat(catalogService.level(game(), 6, Audience.GENERAL).params()).containsEntry("gridSize", 4)
                .containsEntry("sequenceLength", 5).containsEntry("distractorQuestion", true);
        var advanced = catalogService.level(game(), 13, Audience.GENERAL);
        assertThat(advanced.params()).containsEntry("sequenceLength", 6).containsEntry("colored", true)
                .containsEntry("ignoreCount", 2);
        assertThat(advanced.targetResponseMs()).isNull();
    }

    @Test
    void elSupervisadoUsaBotonesGrandesYSostieneAntesDeResponder() {
        assertThat(catalogService.level(game(), 1, Audience.SUPERVISED).params()).containsEntry("mode", "buttons")
                .containsEntry("buttons", 2).containsEntry("sequenceLength", 2).containsEntry("itemDisplayMs", 1500)
                .containsEntry("answerDelayMs", 0);
        assertThat(catalogService.level(game(), 6, Audience.SUPERVISED).params()).containsEntry("buttons", 3)
                .containsEntry("sequenceLength", 3).containsEntry("itemDisplayMs", 1800);
        assertThat(catalogService.level(game(), 13, Audience.SUPERVISED).params()).containsEntry("buttons", 4)
                .containsEntry("sequenceLength", 4).containsEntry("answerDelayMs", 3000)
                .containsEntry("colored", false);
    }
}
