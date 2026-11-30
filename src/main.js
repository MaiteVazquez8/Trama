import { createApp, reactive } from 'vue'
import { createRouter, createWebHistory } from 'vue-router'
import App from './App.vue'
import routes from './router'
import './styles.css'
import { tieneSupabase } from './supabase/client'
import { iniciarTema } from './utils/tema'
import { authService } from './services'

// Aplica el tema (claro/oscuro/automático) antes de montar la app.
iniciarTema()

// Estado global simple de autenticación (se sincroniza con Supabase cuando está configurado)
const authState = reactive({
  usuario: null,
  cargando: true,
  error: null,
  simulado: !tieneSupabase,
  setUsuario(u) { this.usuario = u; this.cargando = false; },
  setCargando(c) { this.cargando = c; },
  setError(e) { this.error = e; this.cargando = false; },
  limpiar() { this.usuario = null; this.cargando = false; this.error = null; },
  get autenticado() { return !!this.usuario; },
  get rol() { return this.usuario ? this.usuario.rol : null; },
  get comision() { return this.usuario ? this.usuario.comision : null; },
})

const router = createRouter({
  history: createWebHistory(),
  routes,
  scrollBehavior(to) {
    if (to.hash) return { el: to.hash, behavior: 'smooth' }
    return { top: 0 }
  },
})

// Restaura la sesión una sola vez, antes de evaluar los guards, para que
// el rol del perfil esté disponible apenas se monta cada vista.
const CLAVE_USUARIO = 'trama-usuario'
let sesionRestaurada = false

export function guardarUsuarioCache(usuario) {
  try {
    if (usuario) localStorage.setItem(CLAVE_USUARIO, JSON.stringify(usuario))
    else localStorage.removeItem(CLAVE_USUARIO)
  } catch (e) {
    // Almacenamiento no disponible: se sigue solo con la sesión de Supabase.
  }
}

async function restaurarSesion() {
  if (sesionRestaurada) return
  sesionRestaurada = true

  // Sincrónico: el perfil queda disponible antes de que termine la consulta.
  try {
    const guardado = localStorage.getItem(CLAVE_USUARIO)
    if (guardado) authState.setUsuario(JSON.parse(guardado))
  } catch (e) {
    // Perfil en caché inválido: se descarta.
  }

  const r = await authService.usuarioActual()
  if (r.exito && r.data) {
    authState.setUsuario(r.data)
    guardarUsuarioCache(r.data)
  }
}

authState.setUsuarioCache = guardarUsuarioCache

router.beforeEach(async (to, from, next) => {
  await restaurarSesion()

  const requiereAuth = to.meta.requiereAuth
  const soloVisitantes = to.meta.soloVisitantes

  if (soloVisitantes && authState.autenticado) {
    next({ name: 'panel' })
    return
  }

  if (requiereAuth && !authState.autenticado) {
    next({ name: 'login', query: { redirect: to.fullPath } })
    return
  }

  if (to.meta.rol && authState.rol !== to.meta.rol) {
    next({ name: 'panel' })
    return
  }

  next()
})

const app = createApp(App)
app.provide('auth', authState)
app.use(router)
app.mount('#app')

export { authState }
