-- ============================================================================
-- TRAMA - SETUP COMPLETO DE SUPABASE (un solo archivo)
-- ----------------------------------------------------------------------------
-- ORDEN:
--   1) Crear los 5 usuarios en Supabase → Authentication → Users → Add user:
--        admin@gmail.com         / admin1234   (administrador)
--        registro@gmail.com      / trama1234   (integrante)
--        mantenimiento@gmail.com / trama1234   (integrante)
--        organizacion@gmail.com  / trama1234   (integrante)
--        comunidad@gmail.com     / trama1234   (comunidad)
--      Confirmá sus emails (o desactivá la confirmación en Auth → Providers).
--   2) Pegá este archivo completo en el SQL Editor y ejecutalo UNA SOLA VEZ.
--
-- SOLO PARA DESARROLLO / DEMOSTRACIÓN.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- RESET OPCIONAL: descomentá este bloque solo si querés empezar de cero.
-- Borra TODAS las tablas y sus datos.
-- ---------------------------------------------------------------------------
-- drop table if exists
--   actividades, problemas_tacho, entregas, acuerdos, reuniones, campañas,
--   tareas, registros_residuo, tachos, perfiles, tipos_residuo, comisiones
--   cascade;

-- #########################################################################
-- 1) ESQUEMA
-- #########################################################################

-- ============================================================================
-- Trama - Esquema inicial de la base de datos (Supabase)
-- Cooperativa escolar para la separación y gestión responsable de residuos
--
-- Ejecutá este script en el Editor SQL de tu proyecto de Supabase.
-- No contiene contraseñas, tokens ni claves secretas.
-- ============================================================================

-- Extensión para UUIDs
create extension if not exists "pgcrypto";

-- --------------------------------------------------------------------------
-- Tablas de catálogo
-- --------------------------------------------------------------------------

create table comisiones (
  id uuid primary key default gen_random_uuid(),
  nombre text not null,
  descripcion text,
  activo boolean not null default true,
  creado_en timestamptz not null default now(),
  actualizado_en timestamptz not null default now()
);

create table tipos_residuo (
  id uuid primary key default gen_random_uuid(),
  nombre text not null,
  categoria text not null check (categoria in ('reciclable','compostable','no-reciclable')),
  descripcion text
);

-- --------------------------------------------------------------------------
-- Usuarios y perfiles (vinculados a Supabase Auth)
-- --------------------------------------------------------------------------

create table perfiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  nombre text not null,
  rol text not null check (rol in ('administrador','integrante','comunidad')),
  comision uuid references comisiones(id),
  activo boolean not null default true,
  creado_en timestamptz not null default now(),
  actualizado_en timestamptz not null default now()
);

-- --------------------------------------------------------------------------
-- Registro de residuos (historial con cancelación lógica)
-- --------------------------------------------------------------------------

create table tachos (
  id uuid primary key default gen_random_uuid(),
  nombre text not null,
  ubicacion text not null,
  tipo_residuo uuid references tipos_residuo(id),
  activo boolean not null default true,
  creado_en timestamptz not null default now()
);

create table registros_residuo (
  id uuid primary key default gen_random_uuid(),
  tipo_residuo uuid not null references tipos_residuo(id),
  cantidad_kg numeric not null check (cantidad_kg >= 0),
  lugar text not null,
  fecha date not null,
  registrado_por uuid not null references perfiles(id),
  estado text not null default 'activo' check (estado in ('activo','cancelado')),
  motivo_cancelacion text,
  cancelado_en timestamptz,
  creado_en timestamptz not null default now(),
  actualizado_en timestamptz not null default now()
);

-- --------------------------------------------------------------------------
-- Tareas de las comisiones (con cancelación lógica)
-- --------------------------------------------------------------------------

create table tareas (
  id uuid primary key default gen_random_uuid(),
  titulo text not null,
  descripcion text,
  comision uuid references comisiones(id),
  responsable uuid references perfiles(id),
  fecha date not null,
  estado text not null default 'pendiente' check (estado in ('pendiente','completada','cancelada')),
  motivo_cancelacion text,
  cancelado_en timestamptz,
  creado_en timestamptz not null default now()
);

-- --------------------------------------------------------------------------
-- Campañas de concientización
-- --------------------------------------------------------------------------

create table campañas (
  id uuid primary key default gen_random_uuid(),
  titulo text not null,
  descripcion text,
  fecha_inicio date not null,
  fecha_fin date not null,
  estado text not null default 'programada' check (estado in ('programada','activa','finalizada')),
  publicado_por uuid references perfiles(id),
  creado_en timestamptz not null default now()
);

-- --------------------------------------------------------------------------
-- Reuniones y acuerdos
-- --------------------------------------------------------------------------

create table reuniones (
  id uuid primary key default gen_random_uuid(),
  fecha date not null,
  temas text not null,
  asistentes text,
  creado_en timestamptz not null default now()
);

create table acuerdos (
  id uuid primary key default gen_random_uuid(),
  reunion uuid references reuniones(id),
  tema text not null,
  decision text not null,
  responsable uuid references perfiles(id),
  fecha_prevista date,
  creado_en timestamptz not null default now()
);

-- --------------------------------------------------------------------------
-- Entregas a la cooperativa externa
-- --------------------------------------------------------------------------

create table entregas (
  id uuid primary key default gen_random_uuid(),
  fecha date not null,
  materiales text not null,
  peso_total_kg numeric check (peso_total_kg >= 0),
  recibido_por text,
  estado text not null default 'programada' check (estado in ('programada','completada','cancelada')),
  creado_en timestamptz not null default now()
);

-- --------------------------------------------------------------------------
-- Problemas reportados de tachos y actividades (participación)
-- --------------------------------------------------------------------------

create table problemas_tacho (
  id uuid primary key default gen_random_uuid(),
  tacho uuid references tachos(id),
  tipo text not null check (tipo in ('lleno','roto','otro')),
  descripcion text,
  reportado_por uuid references perfiles(id),
  fecha date not null,
  estado text not null default 'abierto' check (estado in ('abierto','cerrado')),
  resuelto_en timestamptz,
  creado_en timestamptz not null default now()
);

create table actividades (
  id uuid primary key default gen_random_uuid(),
  titulo text not null,
  tipo text not null check (tipo in ('separacion','concientizacion','recoleccion','otra')),
  fecha date not null,
  participantes integer not null default 0 check (participantes >= 0),
  creado_por uuid references perfiles(id),
  creado_en timestamptz not null default now()
);

-- --------------------------------------------------------------------------
-- Índices para búsquedas y filtros frecuentes
-- --------------------------------------------------------------------------

create index idx_registros_residuo_fecha on registros_residuo(fecha);
create index idx_registros_residuo_tipo on registros_residuo(tipo_residuo);
create index idx_registros_residuo_estado on registros_residuo(estado);
create index idx_registros_residuo_lugar on registros_residuo using gin (to_tsvector('spanish', lugar));

create index idx_tareas_fecha on tareas(fecha);
create index idx_tareas_estado on tareas(estado);
create index idx_tareas_comision on tareas(comision);

create index idx_entregas_fecha on entregas(fecha);
create index idx_entregas_estado on entregas(estado);

create index idx_actividades_fecha on actividades(fecha);
create index idx_problemas_tacho_fecha on problemas_tacho(fecha);

-- --------------------------------------------------------------------------
-- Trigger para mantener actualizado_en automáticamente
-- --------------------------------------------------------------------------

create or replace function actualizar_columna_actualizado_en()
returns trigger as $$
begin
  new.actualizado_en = now();
  return new;
end;
$$ language 'plpgsql';

create trigger trg_perfiles_actualizado_en
  before update on perfiles for each row execute function actualizar_columna_actualizado_en();

create trigger trg_registros_residuo_actualizado_en
  before update on registros_residuo for each row execute function actualizar_columna_actualizado_en();

-- --------------------------------------------------------------------------
-- Políticas de seguridad a nivel de fila (RLS)
-- --------------------------------------------------------------------------

alter table perfiles enable row level security;
alter table comisiones enable row level security;
alter table tipos_residuo enable row level security;
alter table tachos enable row level security;
alter table registros_residuo enable row level security;
alter table tareas enable row level security;
alter table campañas enable row level security;
alter table reuniones enable row level security;
alter table acuerdos enable row level security;
alter table entregas enable row level security;
alter table problemas_tacho enable row level security;
alter table actividades enable row level security;

-- --------------------------------------------------------------------------
-- Helper para RLS: evita recursión infinita. Una política sobre `perfiles`
-- no puede consultar `perfiles` directamente, porque la subconsulta volvería
-- a evaluar las mismas políticas. SECURITY DEFINER ejecuta la consulta con
-- los permisos del dueño de la función, omitiendo RLS. Se crea después de las
-- tablas porque PostgreSQL valida el cuerpo de la función al crearla.
-- --------------------------------------------------------------------------
create or replace function public.tiene_rol(roles text[])
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1 from public.perfiles
    where id = auth.uid()
      and rol = any(roles)
      and activo
  );
$$;

revoke all on function public.tiene_rol(text[]) from public;
grant execute on function public.tiene_rol(text[]) to authenticated;

-- Lectura de catálogos y perfiles: cualquier usuario autenticado
-- (PostgreSQL requiere una política por tabla; no admite listas separadas por coma)
create policy "Comisiones: lectura autenticados"
  on comisiones for select to authenticated using (true);

-- El formulario de registro es público (rol anon), necesita leer las comisiones
create policy "Comisiones: lectura pública"
  on comisiones for select to anon using (true);

create policy "Tipos de residuo: lectura autenticados"
  on tipos_residuo for select to authenticated using (true);

create policy "Tachos: lectura autenticados"
  on tachos for select to authenticated using (true);

create policy "Perfiles: lectura autenticados"
  on perfiles for select to authenticated using (true);

-- Los usuarios leen su propio perfil
create policy "Perfiles: lectura propia"
  on perfiles
  for select
  to authenticated
  using (auth.uid() = id);

-- Solo administrador gestiona perfiles y comisiones
create policy "Admin gestiona perfiles"
  on perfiles
  for all
  to authenticated
  using (
    public.tiene_rol(array['administrador'])
  );

create policy "Admin gestiona comisiones"
  on comisiones
  for all
  to authenticated
  using (
    public.tiene_rol(array['administrador'])
  )
  with check (
    public.tiene_rol(array['administrador'])
  );

-- Auto-registro: cada persona crea SOLO su propio perfil, sin poder
-- autoasignarse el rol de administrador.
create policy "Usuarios: crear su propio perfil"
  on perfiles
  for insert
  to authenticated
  with check (
    auth.uid() = id
    and rol in ('integrante','comunidad')
    and activo = true
  );

create policy "Usuarios: actualizar su propio perfil"
  on perfiles
  for update
  to authenticated
  using (auth.uid() = id)
  with check (
    auth.uid() = id
    and rol in ('integrante','comunidad')
    and activo = true
  );

-- Registros de residuos: lectura autenticados; creación por integrante/admin;
-- actualización/cancelación por el autor o administrador
create policy "Registros: lectura autenticados"
  on registros_residuo
  for select
  to authenticated
  using (true);

create policy "Registros: creación integrante o admin"
  on registros_residuo
  for insert
  to authenticated
  with check (
    auth.uid() = registrado_por
    or public.tiene_rol(array['administrador','integrante'])
  );

create policy "Registros: actualización autor o admin"
  on registros_residuo
  for update
  to authenticated
  using (
    auth.uid() = registrado_por
    or public.tiene_rol(array['administrador'])
  );

-- Tareas: lectura autenticados; creación admin/integrante;
-- actualización/cancelación por responsable o administrador
create policy "Tareas: lectura autenticados"
  on tareas
  for select
  to authenticated
  using (true);

create policy "Tareas: creación admin o integrante"
  on tareas
  for insert
  to authenticated
  with check (
    public.tiene_rol(array['administrador','integrante'])
  );

create policy "Tareas: actualización responsable o admin"
  on tareas
  for update
  to authenticated
  using (
    auth.uid() = responsable
    or public.tiene_rol(array['administrador'])
  );

-- Campañas: lectura autenticados; creación admin/integrante; actualización admin
create policy "Campañas: lectura autenticados"
  on campañas
  for select
  to authenticated
  using (true);

create policy "Campañas: creación admin o integrante"
  on campañas
  for insert
  to authenticated
  with check (
    public.tiene_rol(array['administrador','integrante'])
  );

create policy "Campañas: actualización admin"
  on campañas
  for update
  to authenticated
  using (
    public.tiene_rol(array['administrador'])
  );

-- Reuniones, acuerdos, entregas, problemas de tacho y actividades:
-- lectura autenticados; escritura para admin e integrantes según corresponda
create policy "Reuniones: lectura autenticados"
  on reuniones for select to authenticated using (true);

create policy "Reuniones: creación admin o integrante"
  on reuniones for insert to authenticated
  with check (public.tiene_rol(array['administrador','integrante']));

create policy "Acuerdos: lectura autenticados"
  on acuerdos for select to authenticated using (true);

create policy "Acuerdos: creación admin o integrante"
  on acuerdos for insert to authenticated
  with check (public.tiene_rol(array['administrador','integrante']));

create policy "Entregas: lectura autenticados"
  on entregas for select to authenticated using (true);

create policy "Entregas: creación admin o integrante"
  on entregas for insert to authenticated
  with check (public.tiene_rol(array['administrador','integrante']));

create policy "Problemas tacho: lectura autenticados"
  on problemas_tacho for select to authenticated using (true);

create policy "Problemas tacho: creación admin o integrante"
  on problemas_tacho for insert to authenticated
  with check (
    auth.uid() = reportado_por
    or public.tiene_rol(array['administrador','integrante'])
  );

create policy "Actividades: lectura autenticados"
  on actividades for select to authenticated using (true);

create policy "Actividades: creación admin o integrante"
  on actividades for insert to authenticated
  with check (
    auth.uid() = creado_por
    or public.tiene_rol(array['administrador','integrante'])
  );

-- --------------------------------------------------------------------------
-- Fin del script
-- ============================================================================


-- #########################################################################
-- 2) POLÍTICAS RLS FINALES
-- #########################################################################

-- ============================================================================
-- Trama - Corrección de RLS: recursión infinita en `perfiles`
-- ----------------------------------------------------------------------------
-- Ejecutalo UNA VEZ en el SQL Editor de Supabase sobre una base que ya tenga
-- las tablas creadas. Reemplaza las policies que consultan `perfiles` desde
-- una policy de `perfiles` por una función SECURITY DEFINER.
-- No borra datos: solo elimina y vuelve a crear políticas.
-- ============================================================================

-- --------------------------------------------------------------------------
-- 1. Función helper (SECURITY DEFINER evita la recursión de RLS)
-- --------------------------------------------------------------------------
create or replace function public.tiene_rol(roles text[])
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1 from public.perfiles
    where id = auth.uid()
      and rol = any(roles)
      and activo
  );
$$;

revoke all on function public.tiene_rol(text[]) from public;
grant execute on function public.tiene_rol(text[]) to authenticated;

-- --------------------------------------------------------------------------
-- 2. Eliminar todas las policies existentes de las tablas de la app
-- --------------------------------------------------------------------------
do $$
declare
  tabla text;
  pol record;
begin
  for tabla in
    select unnest(array[
      'perfiles', 'comisiones', 'tipos_residuo', 'tachos',
      'registros_residuo', 'tareas', 'campañas', 'reuniones',
      'acuerdos', 'entregas', 'problemas_tacho', 'actividades'
    ])
  loop
    for pol in
      select policyname from pg_policies
      where schemaname = 'public' and tablename = tabla
    loop
      execute format('drop policy if exists %I on public.%I', pol.policyname, tabla);
    end loop;
  end loop;
end $$;

-- --------------------------------------------------------------------------
-- 3. Recrear las policies sin recursión
-- --------------------------------------------------------------------------

-- Lectura de catálogos y perfiles: cualquier usuario autenticado
create policy "Comisiones: lectura autenticados"
  on comisiones for select to authenticated using (true);

-- El formulario de registro es público (rol anon), necesita leer las comisiones
create policy "Comisiones: lectura pública"
  on comisiones for select to anon using (true);

create policy "Tipos de residuo: lectura autenticados"
  on tipos_residuo for select to authenticated using (true);

create policy "Tachos: lectura autenticados"
  on tachos for select to authenticated using (true);

create policy "Perfiles: lectura autenticados"
  on perfiles for select to authenticated using (true);

-- Los usuarios leen su propio perfil
create policy "Perfiles: lectura propia"
  on perfiles
  for select
  to authenticated
  using (auth.uid() = id);

-- Solo administrador gestiona perfiles y comisiones
create policy "Admin gestiona perfiles"
  on perfiles
  for all
  to authenticated
  using (
    public.tiene_rol(array['administrador'])
  );

create policy "Admin gestiona comisiones"
  on comisiones
  for all
  to authenticated
  using (
    public.tiene_rol(array['administrador'])
  )
  with check (
    public.tiene_rol(array['administrador'])
  );

-- Auto-registro: cada persona crea SOLO su propio perfil, sin poder
-- autoasignarse el rol de administrador.
create policy "Usuarios: crear su propio perfil"
  on perfiles
  for insert
  to authenticated
  with check (
    auth.uid() = id
    and rol in ('integrante','comunidad')
    and activo = true
  );

create policy "Usuarios: actualizar su propio perfil"
  on perfiles
  for update
  to authenticated
  using (auth.uid() = id)
  with check (
    auth.uid() = id
    and rol in ('integrante','comunidad')
    and activo = true
  );

-- Registros de residuos
create policy "Registros: lectura autenticados"
  on registros_residuo
  for select
  to authenticated
  using (true);

create policy "Registros: creación integrante o admin"
  on registros_residuo
  for insert
  to authenticated
  with check (
    auth.uid() = registrado_por
    or public.tiene_rol(array['administrador','integrante'])
  );

create policy "Registros: actualización autor o admin"
  on registros_residuo
  for update
  to authenticated
  using (
    auth.uid() = registrado_por
    or public.tiene_rol(array['administrador'])
  );

-- Tareas
create policy "Tareas: lectura autenticados"
  on tareas
  for select
  to authenticated
  using (true);

create policy "Tareas: creación admin o integrante"
  on tareas
  for insert
  to authenticated
  with check (
    public.tiene_rol(array['administrador','integrante'])
  );

create policy "Tareas: actualización responsable o admin"
  on tareas
  for update
  to authenticated
  using (
    auth.uid() = responsable
    or public.tiene_rol(array['administrador'])
  );

-- Campañas
create policy "Campañas: lectura autenticados"
  on campañas
  for select
  to authenticated
  using (true);

create policy "Campañas: creación admin o integrante"
  on campañas
  for insert
  to authenticated
  with check (
    public.tiene_rol(array['administrador','integrante'])
  );

create policy "Campañas: actualización admin"
  on campañas
  for update
  to authenticated
  using (
    public.tiene_rol(array['administrador'])
  );

-- Reuniones, acuerdos, entregas, problemas de tacho y actividades
create policy "Reuniones: lectura autenticados"
  on reuniones for select to authenticated using (true);

create policy "Reuniones: creación admin o integrante"
  on reuniones for insert to authenticated
  with check (public.tiene_rol(array['administrador','integrante']));

create policy "Acuerdos: lectura autenticados"
  on acuerdos for select to authenticated using (true);

create policy "Acuerdos: creación admin o integrante"
  on acuerdos for insert to authenticated
  with check (public.tiene_rol(array['administrador','integrante']));

create policy "Entregas: lectura autenticados"
  on entregas for select to authenticated using (true);

create policy "Entregas: creación admin o integrante"
  on entregas for insert to authenticated
  with check (public.tiene_rol(array['administrador','integrante']));

create policy "Problemas tacho: lectura autenticados"
  on problemas_tacho for select to authenticated using (true);

create policy "Problemas tacho: creación admin o integrante"
  on problemas_tacho for insert to authenticated
  with check (
    auth.uid() = reportado_por
    or public.tiene_rol(array['administrador','integrante'])
  );

create policy "Actividades: lectura autenticados"
  on actividades for select to authenticated using (true);

create policy "Actividades: creación admin o integrante"
  on actividades for insert to authenticated
  with check (
    auth.uid() = creado_por
    or public.tiene_rol(array['administrador','integrante'])
  );

-- ============================================================================
-- Fin del script
-- ============================================================================


-- #########################################################################
-- 3) CATÁLOGOS BASE
-- #########################################################################

-- ============================================================================
-- Trama - Datos base (seed) para Supabase
-- ----------------------------------------------------------------------------
-- Esta sección se ejecuta dentro del setup completo, después del esquema y las políticas.
-- Carga los catálogos que la app necesita para funcionar: comisiones,
-- tipos de residuo y tachos.
--
-- Es idempotente: podés volver a ejecutarlo sin duplicar registros (usa IDs
-- fijos y `on conflict (id) do nothing`).
-- No incluye contraseñas ni datos personales.
-- ============================================================================

-- --------------------------------------------------------------------------
-- Comisiones
-- --------------------------------------------------------------------------
insert into comisiones (id, nombre, descripcion, activo) values
  ('c0000000-0000-4000-8000-000000000001', 'Organización',    'Coordina actividades, reuniones y el funcionamiento general.', true),
  ('c0000000-0000-4000-8000-000000000002', 'Concientización', 'Desarrolla campañas y materiales informativos.', true),
  ('c0000000-0000-4000-8000-000000000003', 'Mantenimiento',   'Controla los tachos, la señalización y su estado.', true),
  ('c0000000-0000-4000-8000-000000000004', 'Registro',        'Registra los residuos y los datos del proyecto.', true),
  ('c0000000-0000-4000-8000-000000000005', 'Vinculación',     'Coordina las entregas con la cooperativa externa.', true)
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- Tipos de residuo
-- --------------------------------------------------------------------------
insert into tipos_residuo (id, nombre, categoria, descripcion) values
  ('d0000000-0000-4000-8000-000000000001', 'Papel y cartón',   'reciclable',    'Hojas, cajas, cuadernos, envases de cartón.'),
  ('d0000000-0000-4000-8000-000000000002', 'Plásticos',        'reciclable',    'Botellas, envases, bolsas plásticas.'),
  ('d0000000-0000-4000-8000-000000000003', 'Vidrio',           'reciclable',    'Botellas y frascos de vidrio.'),
  ('d0000000-0000-4000-8000-000000000004', 'Metales',          'reciclable',    'Latas, envases metálicos.'),
  ('d0000000-0000-4000-8000-000000000005', 'Orgánico',         'compostable',   'Restos de comida, cáscaras de fruta.'),
  ('d0000000-0000-4000-8000-000000000006', 'Residuos comunes', 'no-reciclable', 'Materiales que no se pueden recuperar.')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- Tachos
-- --------------------------------------------------------------------------
insert into tachos (id, nombre, ubicacion, tipo_residuo, activo) values
  ('e0000000-0000-4000-8000-000000000001', 'Tacho Patio - Papel y cartón',    'Patio central',      'd0000000-0000-4000-8000-000000000001', true),
  ('e0000000-0000-4000-8000-000000000002', 'Tacho Pasillo - Plásticos',       'Pasillo planta baja','d0000000-0000-4000-8000-000000000002', true),
  ('e0000000-0000-4000-8000-000000000003', 'Tacho Kiosco - Residuos comunes', 'Cerca del kiosco',   'd0000000-0000-4000-8000-000000000006', true),
  ('e0000000-0000-4000-8000-000000000004', 'Tacho Taller - Metales',          'Taller escolar',     'd0000000-0000-4000-8000-000000000004', true)
on conflict (id) do nothing;

-- ============================================================================
-- Fin del script
-- ============================================================================


-- #########################################################################
-- 4) DATOS DE PRUEBA
-- #########################################################################

-- ============================================================================
-- Trama - Carga completa de los datos de prueba (equivalente a datosPrueba.js)
-- ----------------------------------------------------------------------------
-- SOLO PARA DESARROLLO / DEMOSTRACIÓN. NO ejecutar en producción.
--
-- Esta sección se ejecuta dentro del setup completo, después de los catálogos.
--
-- IMPORTANTE: los usuarios de Auth NO se crean acá. Crealos desde
-- Supabase → Authentication → Users → Add user, y confirmá sus emails.
-- Este script solo crea los perfiles y carga los datos de prueba.
-- Es idempotente: podés volver a ejecutarlo sin duplicar registros.
-- ============================================================================

-- Validación: todos los usuarios deben existir en Auth antes de cargar datos.
do $$
declare
  faltantes text;
begin
  select string_agg(x.email, ', ') into faltantes
  from (values
    ('admin@gmail.com'), ('registro@gmail.com'), ('mantenimiento@gmail.com'),
    ('organizacion@gmail.com'), ('comunidad@gmail.com')
  ) as x(email)
  where not exists (
    select 1 from auth.users u where lower(u.email) = lower(x.email)
  );

  if faltantes is not null then
    raise exception
      'Faltan usuarios en Auth. Crealos desde Authentication → Users → Add user: %',
      faltantes;
  end if;
end $$;

-- --------------------------------------------------------------------------
-- 1. Perfiles (equivalente a PERFILES en datosPrueba.js)
--    Se busca cada usuario por email para usar el UUID real que generó Auth.
-- --------------------------------------------------------------------------
insert into perfiles (id, email, nombre, rol, activo)
select id, email, 'Administrador', 'administrador', true
from auth.users where lower(email) = lower('admin@gmail.com')
on conflict (id) do nothing;

insert into perfiles (id, email, nombre, rol, activo)
select id, email, 'Integrante Registro', 'integrante', true
from auth.users where lower(email) = lower('registro@gmail.com')
on conflict (id) do nothing;

insert into perfiles (id, email, nombre, rol, activo)
select id, email, 'Integrante Mantenimiento', 'integrante', true
from auth.users where lower(email) = lower('mantenimiento@gmail.com')
on conflict (id) do nothing;

insert into perfiles (id, email, nombre, rol, activo)
select id, email, 'Integrante Organización', 'integrante', true
from auth.users where lower(email) = lower('organizacion@gmail.com')
on conflict (id) do nothing;

insert into perfiles (id, email, nombre, rol, activo)
select id, email, 'Comunidad Educativa', 'comunidad', true
from auth.users where lower(email) = lower('comunidad@gmail.com')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- 2. Registros de residuo (REGISTROS_RESIDUO)
-- --------------------------------------------------------------------------
insert into registros_residuo
  (id, tipo_residuo, cantidad_kg, lugar, fecha, registrado_por, estado, motivo_cancelacion, cancelado_en, creado_en)
values
  ('b0000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000001', 12.5, 'Patio central',       current_date - 5,  (select id from auth.users where lower(email) = 'registro@gmail.com'), 'activo',    null, null, now() - interval '5 days'),
  ('b0000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000002',  8.0, 'Pasillo planta baja', current_date - 4,  (select id from auth.users where lower(email) = 'registro@gmail.com'), 'activo',    null, null, now() - interval '4 days'),
  ('b0000000-0000-4000-8000-000000000003', 'd0000000-0000-4000-8000-000000000006',  5.5, 'Cerca del kiosco',    current_date - 3,  (select id from auth.users where lower(email) = 'registro@gmail.com'), 'activo',    null, null, now() - interval '3 days'),
  ('b0000000-0000-4000-8000-000000000004', 'd0000000-0000-4000-8000-000000000001',  6.2, 'Patio central',       current_date - 2,  (select id from auth.users where lower(email) = 'registro@gmail.com'), 'activo',    null, null, now() - interval '2 days'),
  ('b0000000-0000-4000-8000-000000000005', 'd0000000-0000-4000-8000-000000000004',  3.0, 'Taller escolar',      current_date - 1,  (select id from auth.users where lower(email) = 'registro@gmail.com'), 'activo',    null, null, now() - interval '1 day'),
  ('b0000000-0000-4000-8000-000000000006', 'd0000000-0000-4000-8000-000000000002',  7.5, 'Pasillo planta baja', current_date,      (select id from auth.users where lower(email) = 'registro@gmail.com'), 'activo',    null, null, now()),
  ('b0000000-0000-4000-8000-000000000007', 'd0000000-0000-4000-8000-000000000001',  4.0, 'Patio central',       current_date - 10, (select id from auth.users where lower(email) = 'registro@gmail.com'), 'cancelado', 'Registro duplicado por error de captura', now() - interval '8 days', now() - interval '10 days'),
  ('b0000000-0000-4000-8000-000000000008', 'd0000000-0000-4000-8000-000000000005',  2.5, 'Comedor',             current_date - 6,  (select id from auth.users where lower(email) = 'registro@gmail.com'), 'activo',    null, null, now() - interval '6 days'),
  -- Historial simulado de meses anteriores
  ('b0000000-0000-4000-8000-000000000009', 'd0000000-0000-4000-8000-000000000001',  9.0, 'Patio central',       (date_trunc('month', current_date) - interval '2 months')::date + 2,  (select id from auth.users where lower(email) = 'registro@gmail.com'), 'activo', null, null, now() - interval '70 days'),
  ('b0000000-0000-4000-8000-000000000010', 'd0000000-0000-4000-8000-000000000002',  6.5, 'Pasillo planta baja', (date_trunc('month', current_date) - interval '2 months')::date + 10, (select id from auth.users where lower(email) = 'registro@gmail.com'), 'activo', null, null, now() - interval '62 days'),
  ('b0000000-0000-4000-8000-000000000011', 'd0000000-0000-4000-8000-000000000004',  2.0, 'Taller escolar',      (date_trunc('month', current_date) - interval '2 months')::date + 17, (select id from auth.users where lower(email) = 'registro@gmail.com'), 'activo', null, null, now() - interval '55 days'),
  ('b0000000-0000-4000-8000-000000000012', 'd0000000-0000-4000-8000-000000000001', 11.0, 'Patio central',       (date_trunc('month', current_date) - interval '1 month')::date + 4,  (select id from auth.users where lower(email) = 'registro@gmail.com'), 'activo', null, null, now() - interval '33 days'),
  ('b0000000-0000-4000-8000-000000000013', 'd0000000-0000-4000-8000-000000000002',  9.5, 'Pasillo planta baja', (date_trunc('month', current_date) - interval '1 month')::date + 11, (select id from auth.users where lower(email) = 'registro@gmail.com'), 'activo', null, null, now() - interval '26 days'),
  ('b0000000-0000-4000-8000-000000000014', 'd0000000-0000-4000-8000-000000000003',  4.0, 'Kiosco',              (date_trunc('month', current_date) - interval '1 month')::date + 15, (select id from auth.users where lower(email) = 'registro@gmail.com'), 'activo', null, null, now() - interval '22 days'),
  ('b0000000-0000-4000-8000-000000000015', 'd0000000-0000-4000-8000-000000000005',  3.5, 'Comedor',             (date_trunc('month', current_date) - interval '1 month')::date + 19, (select id from auth.users where lower(email) = 'registro@gmail.com'), 'activo', null, null, now() - interval '18 days')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- 3. Tareas (TAREAS)
-- --------------------------------------------------------------------------
insert into tareas
  (id, titulo, descripcion, comision, responsable, fecha, estado, motivo_cancelacion, cancelado_en, creado_en)
values
  ('f0000000-0000-4000-8000-000000000001', 'Revisar estado de tachos del patio',      'Verificar que los tachos estén en su lugar y con carteles visibles.', 'c0000000-0000-4000-8000-000000000003', (select id from auth.users where lower(email) = 'mantenimiento@gmail.com'), current_date + 2,  'pendiente',  null, null, now() - interval '3 days'),
  ('f0000000-0000-4000-8000-000000000002', 'Registro semanal de residuos',            'Cargar las cantidades recolectadas durante la semana.',              'c0000000-0000-4000-8000-000000000004', (select id from auth.users where lower(email) = 'registro@gmail.com'), current_date + 5,  'pendiente',  null, null, now() - interval '5 days'),
  ('f0000000-0000-4000-8000-000000000003', 'Campaña de concientización en cursos',    'Explicar el funcionamiento de los tachos en 3 cursos.',                'c0000000-0000-4000-8000-000000000002', (select id from auth.users where lower(email) = 'registro@gmail.com'), current_date - 1,  'completada', null, null, now() - interval '10 days'),
  ('f0000000-0000-4000-8000-000000000004', 'Coordinar entrega a cooperativa externa', 'Acordar día de retiro de materiales acumulados.',                    'c0000000-0000-4000-8000-000000000005', (select id from auth.users where lower(email) = 'organizacion@gmail.com'), current_date + 10, 'pendiente',  null, null, now() - interval '2 days'),
  ('f0000000-0000-4000-8000-000000000005', 'Reparar cartel del tacho de plásticos',   'El cartel está roto; reimprimir y colocar.',                         'c0000000-0000-4000-8000-000000000003', (select id from auth.users where lower(email) = 'mantenimiento@gmail.com'), current_date - 8,  'cancelada',  'Se resolvió con cartel de repuesto', now() - interval '12 days', now() - interval '15 days'),
  -- Historial simulado de meses anteriores
  ('f0000000-0000-4000-8000-000000000006', 'Pesaje de residuos',                'Control mensual de materiales recuperados.', 'c0000000-0000-4000-8000-000000000004', (select id from auth.users where lower(email) = 'registro@gmail.com'), (date_trunc('month', current_date) - interval '2 months')::date + 27, 'completada', null, null, now() - interval '75 days'),
  ('f0000000-0000-4000-8000-000000000007', 'Recorrida de tachos del patio',     'Verificación quincenal de ubicación y cartelería.', 'c0000000-0000-4000-8000-000000000003', (select id from auth.users where lower(email) = 'mantenimiento@gmail.com'), (date_trunc('month', current_date) - interval '2 months')::date + 20, 'completada', null, null, now() - interval '70 days'),
  ('f0000000-0000-4000-8000-000000000008', 'Registro mensual',                  'Consolidar los pesajes y registros del mes.', 'c0000000-0000-4000-8000-000000000004', (select id from auth.users where lower(email) = 'registro@gmail.com'), (date_trunc('month', current_date) - interval '2 months')::date + 13, 'completada', null, null, now() - interval '68 days'),
  ('f0000000-0000-4000-8000-000000000009', 'Pesaje de residuos del mes',        'Control mensual de materiales recuperados.', 'c0000000-0000-4000-8000-000000000004', (select id from auth.users where lower(email) = 'registro@gmail.com'), (date_trunc('month', current_date) - interval '1 month')::date + 24,  'completada', null, null, now() - interval '35 days'),
  ('f0000000-0000-4000-8000-000000000010', 'Mantenimiento de tachos de pasillos','Ajuste de ubicación y carteles de pasillos.', 'c0000000-0000-4000-8000-000000000003', (select id from auth.users where lower(email) = 'mantenimiento@gmail.com'), (date_trunc('month', current_date) - interval '1 month')::date + 17,  'completada', null, null, now() - interval '30 days'),
  ('f0000000-0000-4000-8000-000000000011', 'Charla de concientización',         'Explicación del sistema de separación.',      'c0000000-0000-4000-8000-000000000002', (select id from auth.users where lower(email) = 'organizacion@gmail.com'), (date_trunc('month', current_date) - interval '1 month')::date + 8,   'pendiente',  null, null, now() - interval '25 days')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- 4. Campañas (CAMPANIAS)
-- --------------------------------------------------------------------------
insert into "campañas" (id, titulo, descripcion, fecha_inicio, fecha_fin, estado, publicado_por, creado_en)
values
  ('10000000-0000-4000-8000-000000000001', 'Separa bien tu residuo',     'Campaña informativa sobre qué va en cada tacho.',                 current_date - 15, current_date + 15, 'activa',    (select id from auth.users where lower(email) = 'organizacion@gmail.com'), now() - interval '20 days'),
  ('10000000-0000-4000-8000-000000000002', 'Menos residuos mezclados',   'Concientización sobre la reducción de residuos comunes.',        current_date + 1,  current_date + 20, 'programada',(select id from auth.users where lower(email) = 'organizacion@gmail.com'), now() - interval '5 days')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- 5. Reuniones (REUNIONES)
-- --------------------------------------------------------------------------
insert into reuniones (id, fecha, temas, asistentes, creado_en)
values
  ('20000000-0000-4000-8000-000000000001', current_date - 20, 'Organización de comisiones y cronograma mensual.', '4 integrantes', now() - interval '21 days'),
  ('20000000-0000-4000-8000-000000000002', current_date - 10, 'Revisión de registros de residuos y primeros KPI.', '5 integrantes', now() - interval '11 days')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- 6. Acuerdos (ACUERDOS)
-- Nota: en el mock `responsable` era una comisión; acá se guarda un perfil
-- (FK a perfiles), así que se usa el integrante de Organización.
-- --------------------------------------------------------------------------
insert into acuerdos (id, reunion, tema, decision, responsable, fecha_prevista, creado_en)
values
  ('30000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001', 'Días de retiro de materiales', 'Los martes y viernes por la mañana.',          (select id from auth.users where lower(email) = 'organizacion@gmail.com'), current_date + 8,  now() - interval '20 days'),
  ('30000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000002', 'Señalización de tachos',       'Reforzar carteles con ejemplos de residuos.', (select id from auth.users where lower(email) = 'organizacion@gmail.com'), current_date + 12, now() - interval '10 days')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- 7. Entregas (ENTREGAS)
-- --------------------------------------------------------------------------
insert into entregas (id, fecha, materiales, peso_total_kg, recibido_por, estado, creado_en)
values
  ('40000000-0000-4000-8000-000000000001', current_date - 7,  'Papel y cartón, plásticos', 22.0, 'Cooperativa externa - Reciclado Norte', 'completada', now() - interval '8 days'),
  ('40000000-0000-4000-8000-000000000002', current_date + 12, 'Metales',                    null, 'Pendiente de confirmar',             'programada', now() - interval '2 days')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- 8. Problemas de tacho (PROBLEMAS_TACHO)
-- --------------------------------------------------------------------------
insert into problemas_tacho (id, tacho, tipo, descripcion, reportado_por, fecha, estado, resuelto_en, creado_en)
values
  ('50000000-0000-4000-8000-000000000001', 'e0000000-0000-4000-8000-000000000002', 'lleno', 'El tacho de plásticos está lleno y debe vaciarse.',        (select id from auth.users where lower(email) = 'mantenimiento@gmail.com'), current_date - 3,  'abierto', null,                       now() - interval '3 days'),
  ('50000000-0000-4000-8000-000000000002', 'e0000000-0000-4000-8000-000000000003', 'roto',  'La tapa del tacho de residuos comunes está rota.',      (select id from auth.users where lower(email) = 'mantenimiento@gmail.com'), current_date - 12, 'cerrado', now() - interval '10 days', now() - interval '13 days')
on conflict (id) do nothing;

-- --------------------------------------------------------------------------
-- 9. Actividades (ACTIVIDADES)
-- --------------------------------------------------------------------------
insert into actividades (id, titulo, tipo, fecha, participantes, creado_por, creado_en)
values
  ('60000000-0000-4000-8000-000000000001', 'Taller de separación en 5°A',                 'concientizacion', current_date - 12, 25, (select id from auth.users where lower(email) = 'organizacion@gmail.com'), now() - interval '14 days'),
  ('60000000-0000-4000-8000-000000000002', 'Recolección semanal del patio',               'recoleccion',     current_date - 5,   4, (select id from auth.users where lower(email) = 'registro@gmail.com'), now() - interval '7 days'),
  ('60000000-0000-4000-8000-000000000003', 'Taller de separación en 4A',                  'concientizacion', (date_trunc('month', current_date) - interval '2 months')::date + 18, 22, (select id from auth.users where lower(email) = 'organizacion@gmail.com'), now() - interval '66 days'),
  ('60000000-0000-4000-8000-000000000004', 'Jornada de recuperación',                     'recoleccion',     (date_trunc('month', current_date) - interval '1 month')::date + 14,  12, (select id from auth.users where lower(email) = 'registro@gmail.com'), now() - interval '30 days')
on conflict (id) do nothing;

-- ============================================================================
-- Fin del script
-- ============================================================================

-- ============================================================================
-- LIMPIEZA OPCIONAL (no se ejecuta: está comentada)
-- Para borrar usuarios/datos y volver a crearlos desde el dashboard.
-- ============================================================================
-- delete from registros_residuo;
-- delete from tareas;
-- delete from "campañas";
-- delete from acuerdos;
-- delete from reuniones;
-- delete from entregas;
-- delete from problemas_tacho;
-- delete from actividades;
-- delete from perfiles
--   where lower(email) in ('admin@gmail.com','registro@gmail.com',
--     'mantenimiento@gmail.com','organizacion@gmail.com','comunidad@gmail.com');
-- delete from auth.users
--   where lower(email) in ('admin@gmail.com','registro@gmail.com',
--     'mantenimiento@gmail.com','organizacion@gmail.com','comunidad@gmail.com');
-- reindex table auth.users;