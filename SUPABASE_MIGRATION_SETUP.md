# Supabase Migration Setup Guide

This comprehensive guide walks through setting up Supabase and migrating your MyAgoraz backend from Firebase to Supabase.

## Table of Contents

1. [Initial Setup](#initial-setup)
2. [Database Schema](#database-schema)
3. [Environment Configuration](#environment-configuration)
4. [Data Migration](#data-migration)
5. [Integration with Flutter App](#integration-with-flutter-app)
6. [Testing & Verification](#testing--verification)

---

## Initial Setup

### 1. Create Supabase Project

1. Visit [supabase.com](https://supabase.com) and sign up
2. Create a new project
3. Note your project credentials:
   - **Project URL**: `https://YOUR_PROJECT_ID.supabase.co`
   - **Anon Key**: Found in Settings → API
   - **Service Role Key**: Found in Settings → API (use only on backend)

### 2. Install Supabase CLI

```bash
npm install -g supabase
# or
brew install supabase/tap/supabase

# Login to Supabase
supabase login
```

### 3. Link Your Project

```bash
# In your project root
supabase link --project-ref YOUR_PROJECT_ID
```

---

## Database Schema

### Run SQL Scripts to Create Tables

Login to Supabase Dashboard → SQL Editor and run the following scripts:

#### 1. Enable Required Extensions

```sql
-- Enable PostGIS for geo-location features
create extension if not exists "postgis" with schema "extensions";

-- Enable UUID generation
create extension if not exists "uuid-ossp" with schema "extensions";

-- Enable Full-text search
create extension if not exists "fuzzystrmatch" with schema "extensions";
```

#### 2. Create Tables

```sql
-- Users Table
CREATE TABLE IF NOT EXISTS public.users (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  auth_user_id uuid UNIQUE NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  email varchar(255) UNIQUE NOT NULL,
  phone varchar(20),
  name varchar(255) NOT NULL,
  photo_url text,
  role varchar(50) NOT NULL DEFAULT 'customer', -- 'customer', 'store_owner', 'admin'
  metadata jsonb DEFAULT '{}'::jsonb,
  is_active boolean DEFAULT true,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,

  CONSTRAINT valid_role CHECK (role IN ('customer', 'store_owner', 'admin'))
);

-- Stores Table
CREATE TABLE IF NOT EXISTS public.stores (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  owner_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  business_name varchar(255) NOT NULL,
  category varchar(100) NOT NULL,
  description text,
  photo_url text,
  phone varchar(20),
  email varchar(255),
  latitude decimal(10, 8),
  longitude decimal(11, 8),
  city varchar(100),
  address text,
  product_type varchar(50) NOT NULL DEFAULT 'DELIVERY', -- 'DELIVERY' or 'IN_STORE'
  is_active boolean DEFAULT true,
  rating decimal(3, 2) DEFAULT 0,
  review_count integer DEFAULT 0,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,

  CONSTRAINT valid_product_type CHECK (product_type IN ('DELIVERY', 'IN_STORE'))
);

-- Products Table
CREATE TABLE IF NOT EXISTS public.products (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  store_id uuid NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  name varchar(255) NOT NULL,
  description text,
  price decimal(10, 2) NOT NULL,
  quantity integer NOT NULL DEFAULT 0,
  category varchar(100),
  product_type varchar(50) NOT NULL, -- 'DELIVERY' or 'IN_STORE'
  photo_url text,
  store_name varchar(255),
  store_photo_url text,
  latitude decimal(10, 8),
  longitude decimal(11, 8),
  has_offer boolean DEFAULT false,
  offer_text text,
  is_active boolean DEFAULT true,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Delivery Products Table (for faster queries)
CREATE TABLE IF NOT EXISTS public.delivery_products (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  store_id uuid NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  name varchar(255) NOT NULL,
  description text,
  price decimal(10, 2) NOT NULL,
  quantity integer NOT NULL DEFAULT 0,
  category varchar(100),
  product_type varchar(50) NOT NULL,
  photo_url text,
  store_name varchar(255),
  store_photo_url text,
  latitude decimal(10, 8),
  longitude decimal(11, 8),
  has_offer boolean DEFAULT false,
  offer_text text,
  is_active boolean DEFAULT true,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- In-Store Products Table
CREATE TABLE IF NOT EXISTS public.in_store_products (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  store_id uuid NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  name varchar(255) NOT NULL,
  description text,
  price decimal(10, 2) NOT NULL,
  quantity integer NOT NULL DEFAULT 0,
  category varchar(100),
  product_type varchar(50) NOT NULL,
  photo_url text,
  store_name varchar(255),
  store_photo_url text,
  latitude decimal(10, 8),
  longitude decimal(11, 8),
  has_offer boolean DEFAULT false,
  offer_text text,
  is_active boolean DEFAULT true,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Orders Table
CREATE TABLE IF NOT EXISTS public.orders (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  store_id uuid NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  order_number varchar(50) UNIQUE NOT NULL,
  total_price decimal(10, 2) NOT NULL,
  status varchar(50) NOT NULL DEFAULT 'pending',
  order_type varchar(50) NOT NULL, -- 'delivery', 'in_store'
  delivery_address text,
  latitude decimal(10, 8),
  longitude decimal(11, 8),
  payment_method varchar(50) DEFAULT 'cash',
  notes text,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
  delivered_at timestamp with time zone,

  CONSTRAINT valid_status CHECK (status IN ('pending', 'confirmed', 'preparing', 'ready', 'out_for_delivery', 'delivered', 'cancelled'))
);

-- User Orders Linking Table
CREATE TABLE IF NOT EXISTS public.user_orders (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  order_id uuid NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,

  UNIQUE(user_id, order_id)
);

-- Store Orders Linking Table
CREATE TABLE IF NOT EXISTS public.store_orders (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  store_id uuid NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  order_id uuid NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,

  UNIQUE(store_id, order_id)
);

-- Cart Items Table
CREATE TABLE IF NOT EXISTS public.cart_items (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  product_id uuid NOT NULL REFERENCES public.products(id) ON DELETE CASCADE,
  quantity integer NOT NULL DEFAULT 1,
  price decimal(10, 2) NOT NULL,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Deliveries Table
CREATE TABLE IF NOT EXISTS public.deliveries (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  order_id uuid NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  driver_id uuid REFERENCES public.users(id) ON DELETE SET NULL,
  status varchar(50) NOT NULL DEFAULT 'assigned',
  current_latitude decimal(10, 8),
  current_longitude decimal(11, 8),
  notes text,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Reviews Table
CREATE TABLE IF NOT EXISTS public.reviews (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  store_id uuid REFERENCES public.stores(id) ON DELETE CASCADE,
  product_id uuid REFERENCES public.products(id) ON DELETE CASCADE,
  rating integer NOT NULL,
  comment text,
  photo_url text,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,

  CONSTRAINT valid_rating CHECK (rating >= 1 AND rating <= 5)
);

-- Likes Table
CREATE TABLE IF NOT EXISTS public.likes (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  post_id uuid,
  review_id uuid REFERENCES public.reviews(id) ON DELETE CASCADE,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,

  CONSTRAINT check_target CHECK (
    (post_id IS NOT NULL AND review_id IS NULL) OR
    (post_id IS NULL AND review_id IS NOT NULL)
  )
);

-- Favorites Table
CREATE TABLE IF NOT EXISTS public.favorites (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  store_id uuid NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,

  UNIQUE(user_id, store_id)
);

-- Saved Posts Table
CREATE TABLE IF NOT EXISTS public.saved_posts (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  post_id uuid NOT NULL,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,

  UNIQUE(user_id, post_id)
);

-- Notifications Table
CREATE TABLE IF NOT EXISTS public.notifications (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  title varchar(255) NOT NULL,
  body text,
  type varchar(50),
  data jsonb DEFAULT '{}'::jsonb,
  read boolean DEFAULT false,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Messages Table
CREATE TABLE IF NOT EXISTS public.messages (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  sender_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  receiver_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  content text NOT NULL,
  read boolean DEFAULT false,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Rankings Table
CREATE TABLE IF NOT EXISTS public.rankings (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  store_id uuid NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  rank integer NOT NULL,
  score decimal(10, 2) NOT NULL,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,

  UNIQUE(store_id)
);

-- Tables for in-store restaurants
CREATE TABLE IF NOT EXISTS public.tables (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  store_id uuid NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  table_number integer NOT NULL,
  capacity integer NOT NULL,
  is_available boolean DEFAULT true,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Table Orders
CREATE TABLE IF NOT EXISTS public.table_orders (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  table_id uuid NOT NULL REFERENCES public.tables(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  order_id uuid NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Menu Items
CREATE TABLE IF NOT EXISTS public.menu_items (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  store_id uuid NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  name varchar(255) NOT NULL,
  description text,
  price decimal(10, 2) NOT NULL,
  category varchar(100),
  photo_url text,
  is_available boolean DEFAULT true,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);
```

#### 3. Create Indexes for Performance

```sql
-- Users indexes
CREATE INDEX idx_users_email ON public.users(email);
CREATE INDEX idx_users_role ON public.users(role);
CREATE INDEX idx_users_created_at ON public.users(created_at);

-- Stores indexes
CREATE INDEX idx_stores_owner_id ON public.stores(owner_id);
CREATE INDEX idx_stores_category ON public.stores(category);
CREATE INDEX idx_stores_is_active ON public.stores(is_active);
CREATE INDEX idx_stores_location ON public.stores USING GIST (
  ST_SetSRID(ST_MakePoint(longitude, latitude), 4326)
);

-- Products indexes
CREATE INDEX idx_products_store_id ON public.products(store_id);
CREATE INDEX idx_products_category ON public.products(category);
CREATE INDEX idx_products_is_active ON public.products(is_active);

-- Orders indexes
CREATE INDEX idx_orders_user_id ON public.orders(user_id);
CREATE INDEX idx_orders_store_id ON public.orders(store_id);
CREATE INDEX idx_orders_status ON public.orders(status);
CREATE INDEX idx_orders_created_at ON public.orders(created_at);

-- Cart indexes
CREATE INDEX idx_cart_user_id ON public.cart_items(user_id);
CREATE INDEX idx_cart_product_id ON public.cart_items(product_id);

-- Reviews indexes
CREATE INDEX idx_reviews_user_id ON public.reviews(user_id);
CREATE INDEX idx_reviews_store_id ON public.reviews(store_id);
CREATE INDEX idx_reviews_product_id ON public.reviews(product_id);

-- Notifications indexes
CREATE INDEX idx_notifications_user_id ON public.notifications(user_id);
CREATE INDEX idx_notifications_read ON public.notifications(read);
```

#### 4. Enable Row Level Security (RLS)

```sql
-- Enable RLS on all tables
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.stores ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cart_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.favorites ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.saved_posts ENABLE ROW LEVEL SECURITY;

-- Example RLS Policy for users table (users can only see their own data)
CREATE POLICY "Users can view their own profile" ON public.users
  FOR SELECT USING (auth.uid() = auth_user_id);

CREATE POLICY "Users can update their own profile" ON public.users
  FOR UPDATE USING (auth.uid() = auth_user_id);

-- Example RLS Policy for cart (users can only see their own cart)
CREATE POLICY "Users can view their own cart" ON public.cart_items
  FOR SELECT USING (auth.uid() = (SELECT auth_user_id FROM public.users WHERE id = user_id));

-- Add more RLS policies as needed for your business logic
```

#### 5. Configure Storage Buckets

In Supabase Dashboard → Storage:

```sql
-- Create storage buckets
INSERT INTO storage.buckets (id, name, public)
VALUES
  ('profile-images', 'profile-images', true),
  ('product-images', 'product-images', true),
  ('store-images', 'store-images', true),
  ('review-images', 'review-images', true);

-- Set bucket policies
CREATE POLICY "Public Access" ON storage.objects
  FOR SELECT USING (bucket_id IN ('profile-images', 'product-images', 'store-images', 'review-images'));

CREATE POLICY "Authenticated users can upload" ON storage.objects
  FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Users can delete their own files" ON storage.objects
  FOR DELETE USING (auth.uid()::text = (storage.foldername(name))[1]);
```

---

## Environment Configuration

### Add Supabase Credentials to Flutter

1. **Add to `pubspec.yaml`:**

```yaml
dependencies:
  supabase_flutter: ^2.0.0
  postgrest: ^1.0.0
  supabase: ^2.0.0
```

2. **Create `.env` file (never commit this!):**

```
SUPABASE_URL=https://YOUR_PROJECT_ID.supabase.co
SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

3. **Create `lib/config/supabase_config.dart`:**

```dart
class SupabaseConfig {
  static const String projectUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://YOUR_PROJECT_ID.supabase.co',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'YOUR_ANON_KEY',
  );

  static const String servicRoleKey = String.fromEnvironment(
    'SUPABASE_SERVICE_ROLE_KEY',
    defaultValue: 'YOUR_SERVICE_ROLE_KEY',
  );
}
```

4. **Update `main.dart` to initialize Supabase:**

```dart
import 'services/supabase/supabase_client.dart';
import 'config/supabase_config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await SupabaseClientManager.initialize(
    supabaseUrl: SupabaseConfig.projectUrl,
    supabaseAnonKey: SupabaseConfig.anonKey,
  );

  // Test the connection
  final isConnected = await SupabaseClientManager().testConnection();
  if (!isConnected) {
    print('Warning: Could not connect to Supabase');
  }

  runApp(const MyApp());
}
```

---

## Data Migration

### Export Data from Firebase

1. **Export Firestore data:**

```bash
# Using Firebase CLI
firebase firestore:export gs://your-bucket/firestore-export

# Download the export files locally
gsutil -m cp -r gs://your-bucket/firestore-export ./firestore-export
```

2. **Convert Firestore JSON to PostgreSQL:**

Create a migration script (see `migration_helper.dart` in your project).

### Import Data to Supabase

```bash
# Use the PostgreSQL COPY command or API batch insert
# See migration guides in the flutter app for detailed scripts
```

---

## Integration with Flutter App

### Replace Firebase Services

Old (Firebase):

```dart
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  // ... Firebase code
}
```

New (Supabase):

```dart
class SupabaseDBService {
  final SupabaseClientManager _clientManager = SupabaseClientManager();
  // ... Supabase code
}
```

### Update Providers

Update all Riverpod providers to use the new Supabase services instead of Firestore listeners.

---

## Testing & Verification

### 1. Test Authentication

```dart
final authService = SupabaseAuthService();

// Test sign up
await authService.signUpWithEmail(
  email: 'test@example.com',
  password: 'password123',
);

// Test sign in
await authService.signInWithEmail(
  email: 'test@example.com',
  password: 'password123',
);
```

### 2. Test Database Operations

```dart
final userRepo = UserRepository();

// Test create user
await userRepo.createUser(
  userId: 'user123',
  email: 'user@example.com',
  phone: '1234567890',
  name: 'Test User',
  role: 'customer',
);

// Test fetch user
final user = await userRepo.getUserById('user123');
print(user);
```

### 3. Test Storage Operations

```dart
final storageService = SupabaseStorageService();

// Test file upload
final publicUrl = await storageService.uploadProfileImage(
  userId: 'user123',
  imageFile: File('/path/to/image.jpg'),
);

print('Public URL: $publicUrl');
```

### 4. Verify Real-time Subscriptions

```dart
final dbService = SupabaseDBService();

// Listen to changes
dbService.onTableChange(table: 'products').listen((change) {
  print('Product changed: ${change.eventType}');
  print('Data: ${change.newRecord}');
});
```

---

## Troubleshooting

### Common Issues

1. **Authentication Errors**: Ensure PKCE flow is enabled in Supabase settings
2. **RLS Policy Errors**: Check that policies are set up correctly for your auth users
3. **CORS Errors**: Configure CORS in Supabase Dashboard → API Settings
4. **Performance Issues**: Add indexes and check query plans in Supabase Dashboard

### Support

- [Supabase Documentation](https://supabase.com/docs)
- [Supabase Discord](https://discord.supabase.com)
- [Flutter Supabase Plugin](https://github.com/supabase-community/supabase-flutter)

---

## Checklist for Production

- [ ] All Firebase dependencies removed
- [ ] All Supabase services tested
- [ ] RLS policies reviewed and properly configured
- [ ] Storage buckets configured and secured
- [ ] Database backups configured
- [ ] Monitoring and alerting set up
- [ ] Performance tested at scale
- [ ] Real-time subscriptions verified
- [ ] Load testing completed
- [ ] Disaster recovery plan documented
