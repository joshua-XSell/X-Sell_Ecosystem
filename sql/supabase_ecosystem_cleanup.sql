BEGIN;

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION public.is_staff()
RETURNS BOOLEAN AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM public.employees e
    WHERE e.user_id = auth.uid()
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM public.employees e
    WHERE e.user_id = auth.uid() AND COALESCE(e.role, '') = 'admin'
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.can_manage_sitaty()
RETURNS BOOLEAN AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM public.employees e
    WHERE e.user_id = auth.uid() AND COALESCE(e.role, '') = 'admin'
  ) OR EXISTS (
    SELECT 1
    FROM public.employee_permissions ep
    JOIN public.employees e ON e.id = ep.employee_id
    WHERE e.user_id = auth.uid() AND ep.can_manage_sitaty = true
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.can_manage_support()
RETURNS BOOLEAN AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM public.employees e
    WHERE e.user_id = auth.uid() AND COALESCE(e.role, '') = 'admin'
  ) OR EXISTS (
    SELECT 1
    FROM public.employee_permissions ep
    JOIN public.employees e ON e.id = ep.employee_id
    WHERE e.user_id = auth.uid() AND ep.can_manage_support = true
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

ALTER TABLE IF EXISTS public.platform_credentials
  ADD COLUMN IF NOT EXISTS is_active BOOLEAN DEFAULT true;

ALTER TABLE IF EXISTS public.platform_credentials
  ADD COLUMN IF NOT EXISTS created_by UUID;

ALTER TABLE IF EXISTS public.platform_credentials
  DROP CONSTRAINT IF EXISTS platform_credentials_created_by_fkey;

ALTER TABLE IF EXISTS public.platform_credentials
  DROP CONSTRAINT IF EXISTS platform_credentials_created_by_fkey_profiles;

ALTER TABLE IF EXISTS public.platform_credentials
  ADD CONSTRAINT platform_credentials_created_by_fkey_profiles
  FOREIGN KEY (created_by)
  REFERENCES public.profiles(id);

ALTER TABLE IF EXISTS public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.employees ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.employee_permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.clients ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.subscription_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.subscription_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.subscription_request_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.user_subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.platform_credentials ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.help_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.help_videos ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.tickets ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.ticket_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.notifications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS clients_delete_admin ON public.clients;
DROP POLICY IF EXISTS clients_insert_any ON public.clients;
DROP POLICY IF EXISTS clients_select_all ON public.clients;
DROP POLICY IF EXISTS clients_update_owner_or_admin ON public.clients;

DROP POLICY IF EXISTS employees_admin_write ON public.employees;
DROP POLICY IF EXISTS employees_delete_admin_no_self_delete ON public.employees;
DROP POLICY IF EXISTS employees_insert_admin ON public.employees;
DROP POLICY IF EXISTS employees_select_all ON public.employees;
DROP POLICY IF EXISTS employees_update_admin_no_self_demote ON public.employees;

DROP POLICY IF EXISTS admin_delete_permissions ON public.employee_permissions;
DROP POLICY IF EXISTS admin_insert_permissions ON public.employee_permissions;
DROP POLICY IF EXISTS admin_read_all_permissions ON public.employee_permissions;
DROP POLICY IF EXISTS admin_update_permissions ON public.employee_permissions;
DROP POLICY IF EXISTS emp_read_own ON public.employee_permissions;

DROP POLICY IF EXISTS "System can create credentials" ON public.platform_credentials;
DROP POLICY IF EXISTS "Users can view own credentials" ON public.platform_credentials;

DROP POLICY IF EXISTS "Staff can view all tickets" ON public.tickets;
DROP POLICY IF EXISTS "Staff can update all tickets" ON public.tickets;
DROP POLICY IF EXISTS "Users can view own tickets" ON public.tickets;
DROP POLICY IF EXISTS "Users can update own tickets" ON public.tickets;

DROP POLICY IF EXISTS "Staff can view all messages" ON public.ticket_messages;
DROP POLICY IF EXISTS "Staff can create messages on all tickets" ON public.ticket_messages;
DROP POLICY IF EXISTS "Users can view messages for own tickets" ON public.ticket_messages;
DROP POLICY IF EXISTS "Users can create messages for own tickets" ON public.ticket_messages;

DROP POLICY IF EXISTS "Users can insert own subscription" ON public.user_subscriptions;
DROP POLICY IF EXISTS "Users can view own subscription" ON public.user_subscriptions;

DROP POLICY IF EXISTS "Users can view own subscription requests" ON public.subscription_requests;

DROP POLICY IF EXISTS "Users can insert own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can view own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;
DROP POLICY IF EXISTS "Admins/Employees can insert profiles" ON public.profiles;
DROP POLICY IF EXISTS "Admins/Employees can select profiles" ON public.profiles;
DROP POLICY IF EXISTS "Admins/Employees can update profiles" ON public.profiles;

DROP POLICY IF EXISTS "Employees can manage clients" ON public.clients;

DROP POLICY IF EXISTS "Employees can view own employee record" ON public.employees;
DROP POLICY IF EXISTS "Admins can manage employees" ON public.employees;

DROP POLICY IF EXISTS "Employees can view their permissions" ON public.employee_permissions;
DROP POLICY IF EXISTS "Admins can manage permissions" ON public.employee_permissions;

DROP POLICY IF EXISTS "Anyone can view active plans" ON public.subscription_plans;
DROP POLICY IF EXISTS "Authorized employees can manage subscription plans" ON public.subscription_plans;

DROP POLICY IF EXISTS "Users can view own credentials" ON public.platform_credentials;
DROP POLICY IF EXISTS "Authorized employees can manage credentials" ON public.platform_credentials;

DROP POLICY IF EXISTS "Anyone can view help categories" ON public.help_categories;
DROP POLICY IF EXISTS "Admins can manage help categories" ON public.help_categories;

DROP POLICY IF EXISTS "Anyone can view active help videos" ON public.help_videos;
DROP POLICY IF EXISTS "Authenticated users can update view count" ON public.help_videos;
DROP POLICY IF EXISTS "Admins can manage help videos" ON public.help_videos;

DROP POLICY IF EXISTS "Users can view own tickets" ON public.tickets;
DROP POLICY IF EXISTS "Users can create tickets" ON public.tickets;
DROP POLICY IF EXISTS "Users can update own tickets" ON public.tickets;

DROP POLICY IF EXISTS "Users can view messages for tickets" ON public.ticket_messages;
DROP POLICY IF EXISTS "Users can create messages for tickets" ON public.ticket_messages;

DROP POLICY IF EXISTS "Users can view own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users can update own notifications" ON public.notifications;
DROP POLICY IF EXISTS "System can create notifications" ON public.notifications;

DROP POLICY IF EXISTS "Users can create subscription requests" ON public.subscription_requests;
DROP POLICY IF EXISTS "Users can view subscription requests" ON public.subscription_requests;
DROP POLICY IF EXISTS "Users can update own pending requests" ON public.subscription_requests;
DROP POLICY IF EXISTS "Authorized employees can update requests" ON public.subscription_requests;

DROP POLICY IF EXISTS "Users can view messages for subscription requests" ON public.subscription_request_messages;
DROP POLICY IF EXISTS "Users can create messages for subscription requests" ON public.subscription_request_messages;

DROP POLICY IF EXISTS "Users can view own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;

CREATE POLICY "Employees can manage clients" ON public.clients
  FOR ALL USING (public.is_staff()) WITH CHECK (public.is_staff());

CREATE POLICY "Employees can view own employee record" ON public.employees
  FOR SELECT USING (user_id = auth.uid() OR public.is_admin());

CREATE POLICY "Admins can manage employees" ON public.employees
  FOR ALL USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "Employees can view their permissions" ON public.employee_permissions
  FOR SELECT USING (
    employee_id IN (SELECT id FROM public.employees WHERE user_id = auth.uid())
    OR public.is_admin()
  );

CREATE POLICY "Admins can manage permissions" ON public.employee_permissions
  FOR ALL USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "Anyone can view active plans" ON public.subscription_plans
  FOR SELECT USING (is_active = true);

CREATE POLICY "Authorized employees can manage subscription plans" ON public.subscription_plans
  FOR ALL USING (public.can_manage_sitaty()) WITH CHECK (public.can_manage_sitaty());

CREATE POLICY "Users can view own credentials" ON public.platform_credentials
  FOR SELECT USING (auth.uid() = user_id OR public.can_manage_sitaty());

CREATE POLICY "Authorized employees can manage credentials" ON public.platform_credentials
  FOR ALL USING (public.can_manage_sitaty()) WITH CHECK (public.can_manage_sitaty());

CREATE POLICY "Anyone can view help categories" ON public.help_categories
  FOR SELECT USING (is_active = true);

CREATE POLICY "Admins can manage help categories" ON public.help_categories
  FOR ALL USING (public.can_manage_sitaty()) WITH CHECK (public.can_manage_sitaty());

CREATE POLICY "Anyone can view active help videos" ON public.help_videos
  FOR SELECT USING (is_active = true);

CREATE POLICY "Authenticated users can update view count" ON public.help_videos
  FOR UPDATE USING (auth.uid() IS NOT NULL);

CREATE POLICY "Admins can manage help videos" ON public.help_videos
  FOR ALL USING (public.can_manage_sitaty()) WITH CHECK (public.can_manage_sitaty());

CREATE POLICY "Users can view own tickets" ON public.tickets
  FOR SELECT USING (
    auth.uid() = user_id
    OR public.can_manage_support()
    OR public.can_manage_sitaty()
  );

CREATE POLICY "Users can create tickets" ON public.tickets
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own tickets" ON public.tickets
  FOR UPDATE USING (
    auth.uid() = user_id
    OR public.can_manage_support()
    OR public.can_manage_sitaty()
  );

CREATE POLICY "Users can view messages for tickets" ON public.ticket_messages
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.tickets t
      WHERE t.id = ticket_messages.ticket_id
        AND (
          t.user_id = auth.uid()
          OR public.can_manage_support()
          OR public.can_manage_sitaty()
        )
    )
  );

CREATE POLICY "Users can create messages for tickets" ON public.ticket_messages
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.tickets t
      WHERE t.id = ticket_messages.ticket_id
        AND (
          t.user_id = auth.uid()
          OR public.can_manage_support()
          OR public.can_manage_sitaty()
        )
        AND COALESCE(t.status, '') <> 'closed'
    )
  );

CREATE POLICY "Users can view own notifications" ON public.notifications
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can update own notifications" ON public.notifications
  FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "System can create notifications" ON public.notifications
  FOR INSERT WITH CHECK (true);

CREATE POLICY "Users can create subscription requests" ON public.subscription_requests
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can view subscription requests" ON public.subscription_requests
  FOR SELECT USING (auth.uid() = user_id OR public.can_manage_sitaty());

CREATE POLICY "Users can update own pending requests" ON public.subscription_requests
  FOR UPDATE USING (auth.uid() = user_id AND status = 'pending');

CREATE POLICY "Authorized employees can update requests" ON public.subscription_requests
  FOR UPDATE USING (public.can_manage_sitaty());

CREATE POLICY "Users can view messages for subscription requests" ON public.subscription_request_messages
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.subscription_requests r
      WHERE r.id = subscription_request_messages.request_id
        AND (r.user_id = auth.uid() OR public.can_manage_sitaty())
    )
  );

CREATE POLICY "Users can create messages for subscription requests" ON public.subscription_request_messages
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.subscription_requests r
      WHERE r.id = subscription_request_messages.request_id
        AND (r.user_id = auth.uid() OR public.can_manage_sitaty())
    )
  );

CREATE POLICY "Users can view own profile" ON public.profiles
  FOR SELECT USING (auth.uid() = id OR public.can_manage_sitaty());

CREATE POLICY "Users can update own profile" ON public.profiles
  FOR UPDATE USING (auth.uid() = id OR public.can_manage_sitaty());

GRANT USAGE ON SCHEMA public TO anon, authenticated;

GRANT SELECT ON public.subscription_plans TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.subscription_plans TO authenticated;
GRANT SELECT ON public.help_categories TO anon, authenticated;
GRANT SELECT ON public.help_videos TO anon, authenticated;
GRANT UPDATE (view_count) ON public.help_videos TO authenticated;

GRANT SELECT, UPDATE, INSERT ON public.profiles TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.subscription_requests TO authenticated;
GRANT SELECT, INSERT ON public.subscription_request_messages TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.user_subscriptions TO authenticated;
GRANT DELETE ON public.user_subscriptions TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.platform_credentials TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.tickets TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.ticket_messages TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.notifications TO authenticated;

NOTIFY pgrst, 'reload schema';

COMMIT;
