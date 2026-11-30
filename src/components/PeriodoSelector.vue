<template>
  <div class="periodo-selector">
    <label class="periodo-etiqueta" :for="id">Período</label>
    <select :id="id" class="entrada periodo-select" :value="modelValue" @change="$emit('update:modelValue', $event.target.value)">
      <option v-for="clave in meses" :key="clave" :value="clave">{{ nombreMes(clave) }}</option>
      <option v-if="opcionTodos" value="todos">Todos los períodos registrados</option>
    </select>
  </div>
</template>

<script setup>
import { nombreMes } from '@/services/kpi'

const props = defineProps({
  modelValue: { type: String, required: true },
  meses: { type: Array, required: true },
  opcionTodos: { type: Boolean, default: true },
  id: { type: String, default: 'periodo-select' },
})
defineEmits(['update:modelValue'])
</script>

<style scoped>
.periodo-selector {
  display: flex;
  align-items: center;
  gap: 10px;
}

.periodo-etiqueta {
  font-size: 0.8rem;
  font-weight: 800;
  color: var(--texto-suave);
  white-space: nowrap;
}

.periodo-select {
  min-width: 230px;
  padding: 9px 12px;
  border: 1px solid var(--borde);
  border-radius: var(--radio-campo);
  background-color: var(--fondo-tarjeta);
  color: var(--texto);
  font-family: inherit;
  font-size: 0.9rem;
  cursor: pointer;
  transition: border-color 0.15s ease;
}

.periodo-select:hover {
  border-color: var(--borde-fuerte);
}

.periodo-select:focus {
  outline: none;
  border-color: var(--verde-accion);
}

.periodo-select option {
  background-color: var(--fondo-tarjeta);
  color: var(--texto);
}

@media (max-width: 640px) {
  .periodo-selector {
    width: 100%;
    flex-direction: column;
    align-items: flex-start;
    gap: 6px;
  }
  .periodo-select {
    width: 100%;
    min-width: 0;
  }
}
</style>
