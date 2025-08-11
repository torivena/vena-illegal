Config = {}

-- Ot toplama noktaları (Vector3 koordinatları)
Config.PickupLocations = {
    {x = 2207.67, y = 5603.88, z = 53.64},
    {x = 2216.32, y = 5575.3, z = 53.7},
    {x = 2218.69, y = 5575.37, z = 53.71},
    {x = 2220.58, y = 5575.05, z = 53.72},
    {x = 2223.21, y = 5574.91, z = 53.73},
    {x = 2224.88, y = 5574.7, z = 53.77},
    {x = 2227.73, y = 5574.84, z = 53.79},
    {x = 2233.3, y = 5574.15, z = 54.14},
    {x = 2231.15, y = 5574.28, z = 53.93},
    {x = 2234.71, y = 5576.21, z = 54.03},
    {x = 2232.87, y = 5576.61, z = 54.22},
    {x = 2230.65, y = 5576.61, z = 53.97},
    {x = 2228.05, y = 5576.83, z = 53.88},
    {x = 2225.79, y = 5577.08, z = 53.85},
    {x = 2223.48, y = 5577.13, z = 53.84},
    {x = 2216.76, y = 5577.52, z = 53.85},
    {x = 2218.96, y = 5577.29, z = 53.86},
    {x = 2221.07, y = 5577.11, z = 53.84},
    {x = 2233.41, y = 5578.58, z = 54.12},
    {x = 2231.59, y = 5578.64, z = 54.06},
    {x = 2229.6, y = 5578.85, z = 54.0},
    {x = 2227.59, y = 5578.98, z = 53.94},
    {x = 2224.94, y = 5579.13, z = 53.93},
    {x = 2222.69, y = 5579.3, z = 53.92},
    {x = 2220.83, y = 5579.42, z = 53.95},
    {x = 2218.45, y = 5579.63, z = 53.98},
    {x = 2216.48, y = 5579.62, z = 53.95}
}
-- İŞLEME NPC ayarları
Config.ProcessingNPC = {
    model = "a_m_m_hasjew_01",
    coords = vector3(1697.76, 3291.67, 48.92),
    heading = 0.0,
    name = "Otçu S7kuri"
}

-- Satma NPC ayarları
Config.SellingNPC = {
    model = "s_m_m_highsec_01",
    coords = vector3(-888.44, -438.31, 125.13),
    heading = 180.0,
    name = "Vena"
}

-- Toplama ayarları
Config.PickupTime = 5000 -- 5 saniye
Config.PickupDistance = 2.0 -- 2 metre mesafe
Config.RespawnTime = 20000 -- 20 saniye (ms)

-- Verilecek item ayarları
Config.Items = {
    {name = "weed_seed", label = "Ot Tohumu", min = 1, max = 2}
}

-- Animasyon ayarları
Config.Animation = {
    dict = "amb@world_human_gardener_plant@male@base",
    anim = "base",
    flag = 49
}

-- Marker ayarları
Config.Marker = {
    type = 1,
    size = {x = 1.0, y = 1.0, z = 1.0},
    color = {r = 0, g = 255, b = 0, a = 100}
}

-- Bildirim ayarları
Config.Notifications = {
    pickup_start = "Ot toplamaya başladın...",
    pickup_complete = "Ot toplandı!",
    pickup_failed = "Ot toplama iptal edildi!",
    too_far = "Çok uzaktasın!",
    already_picking = "Zaten ot topluyorsun!"
} 