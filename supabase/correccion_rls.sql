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
