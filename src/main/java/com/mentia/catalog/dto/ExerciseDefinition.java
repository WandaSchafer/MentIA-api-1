package com.mentia.catalog.dto;

import java.util.UUID;

import com.mentia.catalog.Audience;
import com.mentia.catalog.domain.Exercise;
import com.mentia.catalog.domain.ExerciseType;
import com.mentia.catalog.domain.Modality;

/**
 * Vista de un ejercicio para otros módulos (sesiones, motor), sin exponer la entidad JPA.
 *
 * @param audience público del juego (E2-25), o null si es para todos
 */
public record ExerciseDefinition(
        UUID id,
        String code,
        String name,
        ExerciseType type,
        UUID categoryId,
        String categoryCode,
        Modality modality,
        String instructions,
        boolean colorDependent,
        Audience audience) {

    public static ExerciseDefinition from(Exercise exercise) {
        return new ExerciseDefinition(exercise.getId(), exercise.getCode(), exercise.getName(), exercise.getType(),
                exercise.getCategory().getId(), exercise.getCategory().getCode(), exercise.getModality(),
                exercise.getInstructions(), exercise.isColorDependent(),
                exercise.getAudience() == null ? null : Audience.valueOf(exercise.getAudience()));
    }
}
