package com.mentia.catalog;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import com.mentia.catalog.dto.VariantDefinition;
import com.mentia.support.IntegrationTest;

/** E2-26: Caza de Símbolos Cambiante, con la escala de cada público. */
class SymbolHuntIntegrationTest extends IntegrationTest {

    @Autowired
    CatalogService catalogService;

    @Autowired
    ExerciseRepository exercises;

    private UUID game() {
        return exercises.findByCode("SYMBOL_SEARCH").orElseThrow().getId();
    }

    @Test
    void elUsuarioComunSumaCambiosDeConsignaVelocidadYParecidos() {
        assertThat(catalogService.level(game(), 1, Audience.GENERAL).params()).containsEntry("gridSize", 4)
                .containsEntry("phases", 1).containsEntry("timed", true).containsEntry("similar", false)
                .containsEntry("penaltyMs", 0);
        assertThat(catalogService.level(game(), 6, Audience.GENERAL).params()).containsEntry("gridSize", 5)
                .containsEntry("phases", 2);
        var advanced = catalogService.level(game(), 13, Audience.GENERAL);
        assertThat(advanced.params()).containsEntry("gridSize", 6).containsEntry("phases", 3)
                .containsEntry("timeLimitMs", 24000).containsEntry("similar", true).containsEntry("penaltyMs", 1500);
        // La consigna cambia cada 8 segundos a medida que suben las consignas.
        var later = catalogService.level(game(), 19, Audience.GENERAL).params();
        assertThat(((Number) later.get("timeLimitMs")).intValue() / ((Number) later.get("phases")).intValue())
                .isEqualTo(8000);
    }

    @Test
    void elSupervisadoJuegaSinApuroYConUnCambioAvisado() {
        var start = catalogService.level(game(), 1, Audience.SUPERVISED);
        assertThat(start.params()).containsEntry("gridCols", 3).containsEntry("gridRows", 3)
                .containsEntry("timed", false).containsEntry("phases", 1).doesNotContainKey("timeLimitMs");
        assertThat(start.targetResponseMs()).isNull();
        assertThat(catalogService.level(game(), 6, Audience.SUPERVISED).params()).containsEntry("gridCols", 3)
                .containsEntry("gridRows", 4).containsEntry("phases", 1);
        assertThat(catalogService.level(game(), 13, Audience.SUPERVISED).params()).containsEntry("gridCols", 4)
                .containsEntry("gridRows", 4).containsEntry("phases", 2).containsEntry("switchPauseMs", 2000);
    }

    @Test
    @SuppressWarnings("unchecked")
    void cadaVarianteTieneObjetivosParaCambiarDeConsigna() {
        for (Audience audience : Audience.values()) {
            for (VariantDefinition variant : catalogService.activeVariants(game(), audience)) {
                List<String> targets = (List<String>) variant.content().get("targets");
                List<String> symbols = (List<String>) variant.content().get("symbols");
                assertThat(targets).as(variant.variantKey()).hasSizeGreaterThanOrEqualTo(2)
                        .contains((String) variant.content().get("target"));
                assertThat(symbols).as(variant.variantKey()).hasSizeGreaterThanOrEqualTo(4)
                        .doesNotContainAnyElementsOf(targets);
                Map<String, List<String>> lookalikes = (Map<String, List<String>>) variant.content().get("lookalikes");
                if (lookalikes != null) {
                    assertThat(targets).containsAll(lookalikes.keySet());
                }
            }
        }
        assertThat(catalogService.activeVariants(game(), Audience.SUPERVISED))
                .allMatch(v -> v.audience() == Audience.SUPERVISED);
    }
}
