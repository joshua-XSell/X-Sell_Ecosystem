BEGIN;

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, avatar_url, email)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', 'User'),
    NEW.raw_user_meta_data->>'avatar_url',
    NEW.email
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID REFERENCES auth.users(id) PRIMARY KEY,
  full_name TEXT NOT NULL,
  company_name TEXT,
  phone TEXT,
  avatar_url TEXT,
  email TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS email TEXT;

INSERT INTO public.profiles (id, full_name, avatar_url, email)
SELECT
  u.id,
  COALESCE(u.raw_user_meta_data->>'full_name', 'User'),
  u.raw_user_meta_data->>'avatar_url',
  u.email
FROM auth.users u
WHERE NOT EXISTS (
  SELECT 1
  FROM public.profiles p
  WHERE p.id = u.id
);

DROP TRIGGER IF EXISTS update_profiles_updated_at ON public.profiles;
CREATE TRIGGER update_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TABLE IF NOT EXISTS public.subscription_plans (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  description TEXT,
  features JSONB DEFAULT '[]'::jsonb,
  initial_cost DECIMAL(10,2) NOT NULL DEFAULT 0,
  monthly_fee DECIMAL(10,2) NOT NULL DEFAULT 0,
  is_active BOOLEAN DEFAULT true,
  is_featured BOOLEAN DEFAULT false,
  display_order INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

DROP TRIGGER IF EXISTS update_subscription_plans_updated_at ON public.subscription_plans;
CREATE TRIGGER update_subscription_plans_updated_at
  BEFORE UPDATE ON public.subscription_plans
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TABLE IF NOT EXISTS public.user_subscriptions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  plan_id UUID REFERENCES public.subscription_plans(id) NOT NULL,
  status TEXT NOT NULL DEFAULT 'active',
  started_at TIMESTAMPTZ DEFAULT NOW(),
  expires_at TIMESTAMPTZ,
  auto_renew BOOLEAN DEFAULT true,
  payment_method TEXT,
  transaction_id TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_user_subscriptions_user_id ON public.user_subscriptions(user_id);
CREATE INDEX IF NOT EXISTS idx_user_subscriptions_status ON public.user_subscriptions(status);

DROP TRIGGER IF EXISTS update_user_subscriptions_updated_at ON public.user_subscriptions;
CREATE TRIGGER update_user_subscriptions_updated_at
  BEFORE UPDATE ON public.user_subscriptions
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TABLE IF NOT EXISTS public.platform_credentials (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE UNIQUE NOT NULL,
  username TEXT UNIQUE NOT NULL,
  password TEXT NOT NULL,
  platform_url TEXT NOT NULL DEFAULT 'https://builder.sitaty.com',
  api_key TEXT UNIQUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  last_accessed TIMESTAMPTZ,
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.platform_credentials
  ADD COLUMN IF NOT EXISTS is_active BOOLEAN DEFAULT true;

ALTER TABLE public.platform_credentials
  ADD COLUMN IF NOT EXISTS created_by UUID;

DROP TRIGGER IF EXISTS update_platform_credentials_updated_at ON public.platform_credentials;
CREATE TRIGGER update_platform_credentials_updated_at
  BEFORE UPDATE ON public.platform_credentials
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

ALTER TABLE public.platform_credentials
  DROP CONSTRAINT IF EXISTS platform_credentials_user_id_fkey;

ALTER TABLE public.platform_credentials
  DROP CONSTRAINT IF EXISTS platform_credentials_user_id_fkey_profiles;

ALTER TABLE public.platform_credentials
  ADD CONSTRAINT platform_credentials_user_id_fkey_profiles
  FOREIGN KEY (user_id)
  REFERENCES public.profiles(id);

ALTER TABLE public.platform_credentials
  DROP CONSTRAINT IF EXISTS platform_credentials_created_by_fkey;

ALTER TABLE public.platform_credentials
  DROP CONSTRAINT IF EXISTS platform_credentials_created_by_fkey_profiles;

ALTER TABLE public.platform_credentials
  ADD CONSTRAINT platform_credentials_created_by_fkey_profiles
  FOREIGN KEY (created_by)
  REFERENCES public.profiles(id);

CREATE TABLE IF NOT EXISTS public.help_categories (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  description TEXT,
  icon TEXT,
  display_order INTEGER DEFAULT 0,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.help_videos (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  title TEXT NOT NULL,
  description TEXT,
  video_url TEXT NOT NULL,
  thumbnail_url TEXT,
  category_id UUID REFERENCES public.help_categories(id) ON DELETE SET NULL,
  duration INTEGER,
  view_count INTEGER DEFAULT 0,
  is_active BOOLEAN DEFAULT true,
  tags TEXT[],
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_help_videos_category_id ON public.help_videos(category_id);

DROP TRIGGER IF EXISTS update_help_videos_updated_at ON public.help_videos;
CREATE TRIGGER update_help_videos_updated_at
  BEFORE UPDATE ON public.help_videos
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TABLE IF NOT EXISTS public.tickets (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  title TEXT NOT NULL,
  category TEXT,
  status TEXT DEFAULT 'open',
  priority TEXT DEFAULT 'normal',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  resolved_at TIMESTAMPTZ,
  resolved_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL
);

CREATE INDEX IF NOT EXISTS idx_tickets_user_id ON public.tickets(user_id);
CREATE INDEX IF NOT EXISTS idx_tickets_status ON public.tickets(status);

DROP TRIGGER IF EXISTS update_tickets_updated_at ON public.tickets;
CREATE TRIGGER update_tickets_updated_at
  BEFORE UPDATE ON public.tickets
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

ALTER TABLE public.tickets
  DROP CONSTRAINT IF EXISTS tickets_user_id_fkey;

ALTER TABLE public.tickets
  DROP CONSTRAINT IF EXISTS tickets_user_id_fkey_profiles;

ALTER TABLE public.tickets
  ADD CONSTRAINT tickets_user_id_fkey_profiles
  FOREIGN KEY (user_id)
  REFERENCES public.profiles(id);

CREATE TABLE IF NOT EXISTS public.ticket_messages (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  ticket_id UUID REFERENCES public.tickets(id) ON DELETE CASCADE NOT NULL,
  user_id UUID REFERENCES public.profiles(id) NOT NULL,
  is_staff BOOLEAN DEFAULT false,
  message TEXT NOT NULL,
  attachments JSONB DEFAULT '[]'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  edited_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_ticket_messages_ticket_id ON public.ticket_messages(ticket_id);

ALTER TABLE public.ticket_messages
  DROP CONSTRAINT IF EXISTS ticket_messages_user_id_fkey;

ALTER TABLE public.ticket_messages
  DROP CONSTRAINT IF EXISTS ticket_messages_user_id_fkey_profiles;

ALTER TABLE public.ticket_messages
  ADD CONSTRAINT ticket_messages_user_id_fkey_profiles
  FOREIGN KEY (user_id)
  REFERENCES public.profiles(id);

CREATE TABLE IF NOT EXISTS public.notifications (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  type TEXT NOT NULL,
  is_read BOOLEAN DEFAULT false,
  action_url TEXT,
  metadata JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  read_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON public.notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_is_read ON public.notifications(is_read);

CREATE TABLE IF NOT EXISTS public.subscription_requests (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  plan_id UUID REFERENCES public.subscription_plans(id) NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending',
  notes TEXT,
  approved_at TIMESTAMPTZ,
  approved_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  rejection_reason TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.subscription_requests
  DROP CONSTRAINT IF EXISTS subscription_requests_user_id_fkey;

ALTER TABLE public.subscription_requests
  DROP CONSTRAINT IF EXISTS subscription_requests_user_id_fkey_profiles;

ALTER TABLE public.subscription_requests
  ADD CONSTRAINT subscription_requests_user_id_fkey_profiles
  FOREIGN KEY (user_id)
  REFERENCES public.profiles(id);

ALTER TABLE public.subscription_requests
  DROP CONSTRAINT IF EXISTS subscription_requests_approved_by_fkey;

ALTER TABLE public.subscription_requests
  DROP CONSTRAINT IF EXISTS subscription_requests_approved_by_fkey_profiles;

ALTER TABLE public.subscription_requests
  ADD CONSTRAINT subscription_requests_approved_by_fkey_profiles
  FOREIGN KEY (approved_by)
  REFERENCES public.profiles(id);

CREATE INDEX IF NOT EXISTS idx_subscription_requests_user_id ON public.subscription_requests(user_id);
CREATE INDEX IF NOT EXISTS idx_subscription_requests_status ON public.subscription_requests(status);

DROP TRIGGER IF EXISTS update_subscription_requests_updated_at ON public.subscription_requests;
CREATE TRIGGER update_subscription_requests_updated_at
  BEFORE UPDATE ON public.subscription_requests
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TABLE IF NOT EXISTS public.subscription_request_messages (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  request_id UUID REFERENCES public.subscription_requests(id) ON DELETE CASCADE NOT NULL,
  user_id UUID REFERENCES public.profiles(id) NOT NULL,
  is_staff BOOLEAN DEFAULT false,
  message TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_request_messages_request_id ON public.subscription_request_messages(request_id);
CREATE INDEX IF NOT EXISTS idx_request_messages_created_at ON public.subscription_request_messages(created_at);

CREATE TABLE IF NOT EXISTS public.employees (
  id BIGSERIAL PRIMARY KEY,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  name TEXT,
  title TEXT,
  "profilePic" TEXT,
  manager TEXT,
  mobile TEXT,
  email TEXT,
  start_date DATE,
  birth_date DATE,
  role TEXT DEFAULT 'employee',
  user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL
);

ALTER TABLE public.employees
  ADD COLUMN IF NOT EXISTS training_step INTEGER DEFAULT 0;

ALTER TABLE public.employees
  ADD COLUMN IF NOT EXISTS training_completed_at TIMESTAMPTZ;

CREATE OR REPLACE FUNCTION public.mark_training_complete()
RETURNS BOOLEAN AS $$
DECLARE
  emp_id BIGINT;
BEGIN
  SELECT id INTO emp_id
  FROM public.employees
  WHERE user_id = auth.uid()
  LIMIT 1;

  IF emp_id IS NULL THEN
    RETURN false;
  END IF;

  UPDATE public.employees
  SET training_step = 3,
      training_completed_at = NOW()
  WHERE id = emp_id;

  RETURN true;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM information_schema.columns
    WHERE table_schema = 'public'
      AND table_name = 'employees'
      AND column_name = 'profilepic'
  ) AND NOT EXISTS (
    SELECT 1
    FROM information_schema.columns
    WHERE table_schema = 'public'
      AND table_name = 'employees'
      AND column_name = 'profilePic'
  ) THEN
    EXECUTE 'ALTER TABLE public.employees RENAME COLUMN profilepic TO "profilePic"';
  END IF;
END $$;

ALTER TABLE public.employees ADD COLUMN IF NOT EXISTS "profilePic" TEXT;

CREATE INDEX IF NOT EXISTS idx_employees_user_id ON public.employees(user_id);

CREATE TABLE IF NOT EXISTS public.employee_permissions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  employee_id INT8 REFERENCES public.employees(id) ON DELETE CASCADE NOT NULL,
  granted_by INT8 REFERENCES public.employees(id) ON DELETE SET NULL,
  granted_at TIMESTAMPTZ DEFAULT NOW(),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(employee_id)
);

CREATE TABLE IF NOT EXISTS public.employee_applications (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  first_name TEXT NOT NULL,
  last_name TEXT NOT NULL,
  age INTEGER,
  has_sales_experience BOOLEAN,
  sales_experience_years INTEGER,
  phone_contacts_count INTEGER,
  currently_employed BOOLEAN,
  current_employer TEXT,
  current_title TEXT,
  mobile TEXT,
  email TEXT,
  national_id_path TEXT,
  status TEXT NOT NULL DEFAULT 'pending',
  reviewed_by INT8 REFERENCES public.employees(id) ON DELETE SET NULL,
  reviewed_at TIMESTAMPTZ,
  rejection_reason TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id)
);

DROP TRIGGER IF EXISTS update_employee_applications_updated_at ON public.employee_applications;
CREATE TRIGGER update_employee_applications_updated_at
  BEFORE UPDATE ON public.employee_applications
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE INDEX IF NOT EXISTS idx_employee_applications_status ON public.employee_applications(status);
CREATE INDEX IF NOT EXISTS idx_employee_applications_user_id ON public.employee_applications(user_id);

ALTER TABLE public.employee_permissions
  ADD COLUMN IF NOT EXISTS can_manage_sitaty BOOLEAN DEFAULT false;

ALTER TABLE public.employee_permissions
  ADD COLUMN IF NOT EXISTS can_manage_support BOOLEAN DEFAULT false;

CREATE INDEX IF NOT EXISTS idx_employee_permissions_employee_id ON public.employee_permissions(employee_id);
CREATE INDEX IF NOT EXISTS idx_employee_permissions_can_manage_sitaty ON public.employee_permissions(can_manage_sitaty);
CREATE INDEX IF NOT EXISTS idx_employee_permissions_can_manage_support ON public.employee_permissions(can_manage_support);

DROP TRIGGER IF EXISTS update_employee_permissions_updated_at ON public.employee_permissions;
CREATE TRIGGER update_employee_permissions_updated_at
  BEFORE UPDATE ON public.employee_permissions
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TABLE IF NOT EXISTS public.clients (
  id BIGSERIAL PRIMARY KEY,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  customer_name TEXT,
  opportunity_name TEXT,
  stage TEXT,
  project_type TEXT,
  contact_person TEXT,
  email TEXT,
  mobile TEXT,
  customer_website TEXT,
  deal_closing_date DATE,
  opportunity_owner_id INT8 REFERENCES public.employees(id) ON DELETE SET NULL
);

CREATE INDEX IF NOT EXISTS idx_clients_created_at ON public.clients(created_at);
CREATE INDEX IF NOT EXISTS idx_clients_opportunity_owner_id ON public.clients(opportunity_owner_id);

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

CREATE OR REPLACE FUNCTION public.is_authorized_employee(user_uid UUID)
RETURNS BOOLEAN AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM public.employees e
    WHERE e.user_id = user_uid AND COALESCE(e.role, '') = 'admin'
  ) OR EXISTS (
    SELECT 1
    FROM public.employee_permissions ep
    JOIN public.employees e ON e.id = ep.employee_id
    WHERE e.user_id = user_uid AND ep.can_manage_sitaty = true
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.get_bool_permission_keys()
RETURNS TABLE(key TEXT) AS $$
BEGIN
  RETURN QUERY
  SELECT c.column_name::text
  FROM information_schema.columns c
  WHERE c.table_schema = 'public'
    AND c.table_name = 'employee_permissions'
    AND c.data_type = 'boolean'
  ORDER BY c.column_name;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE VIEW public.authorized_employees AS
SELECT
  e.id,
  e.user_id,
  e.name,
  e.email,
  e.role,
  CASE
    WHEN COALESCE(e.role, '') = 'admin' THEN true
    ELSE COALESCE(ep.can_manage_sitaty, false)
  END as can_manage_sitaty,
  COALESCE(e.role, '') = 'admin' as is_admin,
  ep.granted_by,
  ep.granted_at
FROM public.employees e
LEFT JOIN public.employee_permissions ep ON ep.employee_id = e.id
WHERE COALESCE(e.role, '') = 'admin' OR ep.can_manage_sitaty = true;

DO $$
DECLARE
  r RECORD;
BEGIN
  FOR r IN (
    SELECT policyname, tablename
    FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename IN (
        'profiles',
        'subscription_plans',
        'user_subscriptions',
        'platform_credentials',
        'help_categories',
        'help_videos',
        'tickets',
        'ticket_messages',
        'notifications',
        'subscription_requests',
        'subscription_request_messages',
        'employees',
        'employee_permissions',
        'clients',
        'employee_applications'
      )
  ) LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.policyname, r.tablename);
  END LOOP;
END $$;

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscription_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.platform_credentials ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.help_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.help_videos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tickets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ticket_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscription_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscription_request_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.employees ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.employee_permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.clients ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.employee_applications ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own profile" ON public.profiles
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON public.profiles
  FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users can insert own profile" ON public.profiles
  FOR INSERT WITH CHECK (auth.uid() = id);

CREATE POLICY "Anyone can view active plans" ON public.subscription_plans
  FOR SELECT USING (is_active = true);

CREATE POLICY "Admins can manage plans" ON public.subscription_plans
  FOR ALL USING (public.can_manage_sitaty()) WITH CHECK (public.can_manage_sitaty());

CREATE POLICY "Users can view own subscription" ON public.user_subscriptions
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Authorized employees can manage subscriptions" ON public.user_subscriptions
  FOR ALL USING (public.can_manage_sitaty()) WITH CHECK (public.can_manage_sitaty());

CREATE POLICY "Users can view own credentials" ON public.platform_credentials
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "System can create credentials" ON public.platform_credentials
  FOR INSERT WITH CHECK (auth.uid() = user_id OR public.can_manage_sitaty());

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

CREATE POLICY "Employees can view own employee record" ON public.employees
  FOR SELECT USING (user_id = auth.uid() OR public.is_admin());

CREATE POLICY "Admins can manage employees" ON public.employees
  FOR ALL USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "Employees can view own application" ON public.employee_applications
  FOR SELECT USING (auth.uid() = user_id OR public.is_admin());

CREATE POLICY "Users can create own application" ON public.employee_applications
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own pending application" ON public.employee_applications
  FOR UPDATE USING (auth.uid() = user_id AND status = 'pending');

CREATE POLICY "Admins can review applications" ON public.employee_applications
  FOR UPDATE USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "Employees can view their permissions" ON public.employee_permissions
  FOR SELECT USING (
    employee_id IN (SELECT id FROM public.employees WHERE user_id = auth.uid())
    OR public.is_admin()
  );

CREATE POLICY "Admins can manage permissions" ON public.employee_permissions
  FOR ALL USING (public.is_admin()) WITH CHECK (public.is_admin());

CREATE POLICY "Employees can manage clients" ON public.clients
  FOR ALL USING (public.is_staff()) WITH CHECK (public.is_staff());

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

GRANT SELECT ON public.employee_permissions TO authenticated;
GRANT SELECT ON public.employees TO authenticated;
GRANT SELECT ON public.authorized_employees TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.clients TO authenticated;

GRANT SELECT, INSERT, UPDATE ON public.employee_applications TO authenticated;

GRANT EXECUTE ON FUNCTION public.is_staff() TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated;
GRANT EXECUTE ON FUNCTION public.can_manage_sitaty() TO authenticated;
GRANT EXECUTE ON FUNCTION public.can_manage_support() TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_authorized_employee(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_bool_permission_keys() TO authenticated;
GRANT EXECUTE ON FUNCTION public.mark_training_complete() TO authenticated;

INSERT INTO storage.buckets (id, name, public)
VALUES ('national_id', 'national_id', false)
ON CONFLICT (id) DO NOTHING;

DO $$
BEGIN
  BEGIN
    ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;

    DROP POLICY IF EXISTS "Applicants can upload national_id" ON storage.objects;
    CREATE POLICY "Applicants can upload national_id" ON storage.objects
      FOR INSERT TO authenticated
      WITH CHECK (bucket_id = 'national_id' AND auth.uid() = owner);

    DROP POLICY IF EXISTS "Applicants can read own national_id" ON storage.objects;
    CREATE POLICY "Applicants can read own national_id" ON storage.objects
      FOR SELECT TO authenticated
      USING (bucket_id = 'national_id' AND (auth.uid() = owner OR public.is_admin()));

    DROP POLICY IF EXISTS "Admins can manage national_id" ON storage.objects;
    CREATE POLICY "Admins can manage national_id" ON storage.objects
      FOR ALL TO authenticated
      USING (bucket_id = 'national_id' AND public.is_admin())
      WITH CHECK (bucket_id = 'national_id' AND public.is_admin());
  EXCEPTION WHEN insufficient_privilege THEN
    RAISE NOTICE 'Skipping storage.objects RLS/policies (must be owner of storage.objects). Run this section as postgres (Dashboard SQL editor) or table owner.';
  END;
END $$;

NOTIFY pgrst, 'reload schema';

COMMIT;
