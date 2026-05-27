-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Create agents table
CREATE TABLE agents (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    image_url TEXT,
    phone VARCHAR(50),
    email VARCHAR(255) UNIQUE NOT NULL,
    specialties TEXT[] DEFAULT '{}',
    properties_count INTEGER DEFAULT 0,
    rating DECIMAL(2,1) DEFAULT 0.0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create properties table
CREATE TABLE properties (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    price DECIMAL(12,2) NOT NULL,
    location VARCHAR(255) NOT NULL,
    bedrooms INTEGER NOT NULL,
    bathrooms INTEGER NOT NULL,
    area INTEGER NOT NULL, -- in square feet
    property_type VARCHAR(50) NOT NULL CHECK (property_type IN ('Villa', 'Apartment', 'House', 'Penthouse', 'Townhouse', 'Condo')),
    image_urls TEXT[] DEFAULT '{}',
    featured BOOLEAN DEFAULT FALSE,
    agent_id UUID REFERENCES agents(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create user_profiles table
CREATE TABLE user_profiles (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    first_name VARCHAR(255),
    last_name VARCHAR(255),
    phone VARCHAR(50),
    preferences JSONB DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(user_id)
);

-- Create saved_properties table
CREATE TABLE saved_properties (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    property_id UUID REFERENCES properties(id) ON DELETE CASCADE,
    saved_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(user_id, property_id)
);

-- Create viewed_properties table
CREATE TABLE viewed_properties (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    property_id UUID REFERENCES properties(id) ON DELETE CASCADE,
    viewed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create notifications table
CREATE TABLE notifications (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    type VARCHAR(50) NOT NULL CHECK (type IN ('price_drop', 'new_listing', 'tour_reminder', 'market_update')),
    title VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for better performance
CREATE INDEX idx_properties_agent_id ON properties(agent_id);
CREATE INDEX idx_properties_featured ON properties(featured);
CREATE INDEX idx_properties_property_type ON properties(property_type);
CREATE INDEX idx_properties_price ON properties(price);
CREATE INDEX idx_properties_location ON properties(location);
CREATE INDEX idx_saved_properties_user_id ON saved_properties(user_id);
CREATE INDEX idx_viewed_properties_user_id ON viewed_properties(user_id);
CREATE INDEX idx_notifications_user_id ON notifications(user_id);
CREATE INDEX idx_notifications_read ON notifications(read);

-- Create updated_at trigger function
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Create triggers for updated_at
CREATE TRIGGER update_agents_updated_at BEFORE UPDATE ON agents FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_properties_updated_at BEFORE UPDATE ON properties FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_user_profiles_updated_at BEFORE UPDATE ON user_profiles FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Enable Row Level Security (RLS)
ALTER TABLE user_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE saved_properties ENABLE ROW LEVEL SECURITY;
ALTER TABLE viewed_properties ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

-- Create RLS policies
-- User profiles: users can only see and modify their own profile
CREATE POLICY "Users can view own profile" ON user_profiles FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own profile" ON user_profiles FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own profile" ON user_profiles FOR UPDATE USING (auth.uid() = user_id);

-- Saved properties: users can only see and modify their own saved properties
CREATE POLICY "Users can view own saved properties" ON saved_properties FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own saved properties" ON saved_properties FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can delete own saved properties" ON saved_properties FOR DELETE USING (auth.uid() = user_id);

-- Viewed properties: users can only see and modify their own viewed properties
CREATE POLICY "Users can view own viewed properties" ON viewed_properties FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own viewed properties" ON viewed_properties FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Notifications: users can only see and modify their own notifications
CREATE POLICY "Users can view own notifications" ON notifications FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can update own notifications" ON notifications FOR UPDATE USING (auth.uid() = user_id);

-- Public read access for agents and properties
ALTER TABLE agents ENABLE ROW LEVEL SECURITY;
ALTER TABLE properties ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can view agents" ON agents FOR SELECT USING (true);
CREATE POLICY "Anyone can view properties" ON properties FOR SELECT USING (true);

-- Insert sample data
INSERT INTO agents (name, title, description, image_url, phone, email, specialties, properties_count, rating) VALUES
('John Smith', 'Senior Real Estate Agent', 'Specializing in luxury properties with 10+ years experience', 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?ixlib=rb-4.0.3&auto=format&fit=crop&w=300&q=80', '(555) 123-4567', 'john.smith@propertyvision.com', ARRAY['Luxury Homes', 'Commercial'], 45, 4.9),
('Sarah Johnson', 'Property Specialist', 'Expert in residential properties and first-time buyers', 'https://images.unsplash.com/photo-1494790108755-2616b612b786?ixlib=rb-4.0.3&auto=format&fit=crop&w=300&q=80', '(555) 234-5678', 'sarah.johnson@propertyvision.com', ARRAY['Residential', 'First-time Buyers'], 38, 4.8),
('Michael Davis', 'Investment Advisor', 'Focused on investment properties and market analysis', 'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?ixlib=rb-4.0.3&auto=format&fit=crop&w=300&q=80', '(555) 345-6789', 'michael.davis@propertyvision.com', ARRAY['Investment', 'Analysis'], 52, 4.9),
('Emily Rodriguez', 'Luxury Property Consultant', 'Specializing in high-end residential and commercial properties', 'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?ixlib=rb-4.0.3&auto=format&fit=crop&w=300&q=80', '(555) 456-7890', 'emily.rodriguez@propertyvision.com', ARRAY['Luxury', 'High-end'], 29, 4.7),
('David Wilson', 'Commercial Real Estate Agent', 'Expert in commercial properties and business real estate', 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?ixlib=rb-4.0.3&auto=format&fit=crop&w=300&q=80', '(555) 567-8901', 'david.wilson@propertyvision.com', ARRAY['Commercial', 'Business'], 41, 4.8),
('Lisa Chen', 'Residential Property Expert', 'Helping families find their perfect home for over 8 years', 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?ixlib=rb-4.0.3&auto=format&fit=crop&w=300&q=80', '(555) 678-9012', 'lisa.chen@propertyvision.com', ARRAY['Residential', 'Family Homes'], 33, 4.9);

-- Insert sample properties
INSERT INTO properties (title, description, price, location, bedrooms, bathrooms, area, property_type, image_urls, featured, agent_id) VALUES
('Modern Villa', 'Luxury 4-bedroom villa with panoramic city views', 1250000, 'Beverly Hills, CA', 4, 3, 3200, 'Villa', ARRAY['https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=80'], true, (SELECT id FROM agents WHERE email = 'john.smith@propertyvision.com')),
('Contemporary Apartment', 'Stylish 2-bedroom apartment in downtown', 750000, 'Downtown, NY', 2, 2, 1800, 'Apartment', ARRAY['https://images.unsplash.com/photo-1600607687939-ce8a6c25118c?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=80'], true, (SELECT id FROM agents WHERE email = 'sarah.johnson@propertyvision.com')),
('Family Home', 'Spacious 3-bedroom home with garden', 650000, 'Suburban Area, TX', 3, 2, 2400, 'House', ARRAY['https://images.unsplash.com/photo-1600566753190-17f0baa2a6c3?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=80'], false, (SELECT id FROM agents WHERE email = 'sarah.johnson@propertyvision.com')),
('Luxury Penthouse', 'Exclusive penthouse with premium amenities', 2500000, 'Manhattan, NY', 5, 4, 4500, 'Penthouse', ARRAY['https://images.unsplash.com/photo-1545324418-cc1a3fa10c00?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=80'], true, (SELECT id FROM agents WHERE email = 'emily.rodriguez@propertyvision.com')),
('Cozy Townhouse', 'Charming townhouse in quiet neighborhood', 450000, 'Portland, OR', 2, 1, 1600, 'Townhouse', ARRAY['https://images.unsplash.com/photo-1558618666-fcd25c85cd64?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=80'], false, (SELECT id FROM agents WHERE email = 'lisa.chen@propertyvision.com')),
('Beachfront Condo', 'Stunning oceanfront condominium', 950000, 'Miami Beach, FL', 3, 2, 2100, 'Condo', ARRAY['https://images.unsplash.com/photo-1512917774080-9991f1c4c750?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=80'], false, (SELECT id FROM agents WHERE email = 'michael.davis@propertyvision.com'));

-- Function to automatically create user profile on signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.user_profiles (user_id, first_name, last_name)
  VALUES (
    NEW.id,
    NEW.raw_user_meta_data->>'first_name',
    NEW.raw_user_meta_data->>'last_name'
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to create user profile on signup
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
