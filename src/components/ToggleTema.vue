<template>
  <button
    class="toggle-tema"
    type="button"
    :aria-label="esOscuro ? 'Activar modo claro' : 'Activar modo oscuro'"
    :title="esOscuro ? 'Activar modo claro' : 'Activar modo oscuro'"
    @click="alternar"
  >
    <svg v-if="esOscuro" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"
      stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
      <circle cx="12" cy="12" r="4" />
      <path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4" />
    </svg>
    <svg v-else viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"
      stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
      <path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8Z" />
    </svg>
    <span class="toggle-tema-texto">{{ esOscuro ? 'Modo claro' : 'Modo oscuro' }}</span>
  </button>
</template>

<script setup>
import { computed } from 'vue'
import { temaEfectivo, guardarTema } from '@/utils/tema'

const esOscuro = computed(() => temaEfectivo.value === 'oscuro')

function alternar() {
  guardarTema(esOscuro.value ? 'claro' : 'oscuro')
}
</script>

<style scoped>
.toggle-tema {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 7px;
  padding: 7px 13px;
  border: 1px solid var(--borde);
  border-radius: var(--radio-pill);
  background-color: var(--fondo-tarjeta);
  color: var(--texto-suave);
  font-family: inherit;
  font-size: 0.78rem;
  font-weight: 800;
  line-height: 1;
  cursor: pointer;
  transition: border-color 0.15s ease, color 0.15s ease;
}

.toggle-tema:hover {
  border-color: var(--verde-accion);
  color: var(--verde-accion);
}

.toggle-tema svg {
  width: 15px;
  height: 15px;
  flex: none;
}

@media (max-width: 640px) {
  .toggle-tema { padding: 8px; }
  .toggle-tema-texto { display: none; }
}
</style>
