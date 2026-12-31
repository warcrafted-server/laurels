local _, NS = ...
NS.Data = NS.Data or {}

-- Estadísticas internas del cliente: las suyas tampoco se ven en la ventana original.
NS.Data.hiddenStatistics = {
    [593] = true, [926] = true, [1097] = true, [2396] = true, [2397] = true,
    [15329] = true, [15330] = true, [15331] = true, [15332] = true, [15333] = true,
    [15334] = true, [15335] = true, [15578] = true, [19563] = true, [61515] = true,
    [63590] = true, [63592] = true, [63593] = true,
    -- «Media de oro ganado al día»: el cliente devuelve el total, no la media.
    [753] = true,
}

-- El cliente no las guarda: se cuentan desde que se instala el addon.
NS.Data.ownStatistics = {
    [344] = "bandage", [345] = "healthpotion", [346] = "drink", [347] = "food",
    [811] = "flask", [812] = "healthstone", [922] = "manapotion", [923] = "elixir",
    [321] = "deaths:instance", [918] = "deaths:party", [917] = "deaths:raid10",
    [64183] = "deaths:raid20", [64185] = "deaths:raid40",
    [56] = "deaths:ws", [57] = "deaths:av", [59] = "deaths:ab",
}

-- Las que el cliente deja vacías pero se pueden leer en otra de sus ventanas.
NS.Data.readStatistics = {
    [1466] = "allianceExalted", [377] = "exalted", [378] = "revered", [529] = "honored",
    [1200] = "secondaryMaxed", [1201] = "primaryMaxed", [1202] = "weaponsMaxed", [281] = "firstAid",
    [928] = "bankTabs", [339] = "mounts", [338] = "pets", [927] = "epicsEquipped",
}

-- Orden de las categorías en la ventana original.
NS.Data.statisticOrder = {
    [130] = 1, [140] = 1.1, [145] = 1.2, [147] = 1.3, [191] = 1.4,
    [21] = 2, [153] = 2.1, [154] = 2.2, [141] = 3,
    [14807] = 4, [14821] = 4.1,
    [128] = 5, [135] = 5.1, [136] = 5.2, [137] = 5.3,
    [122] = 6, [124] = 6.1, [125] = 6.2, [126] = 6.3, [127] = 6.4,
    [133] = 7, [132] = 8, [178] = 8.1, [173] = 8.2, [134] = 9, [131] = 10,
}
