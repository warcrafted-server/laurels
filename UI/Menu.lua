local _, NS = ...
NS.Menu = {}
function NS.Menu.Open(owner)
    if not MenuUtil or not MenuUtil.CreateContextMenu then return NS.Options:Open() end
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle("Laurels")
        root:CreateButton(NS.L.ACHIEVEMENTS, function() NS.Host.Open("achievements") end)
        root:CreateButton(NS.L.STATISTICS, function() NS.Host.Open("statistics") end)
        if NS.Route.Active() then root:CreateButton(NS.L.ROUTE_STOP, NS.Route.Stop) end
        root:CreateDivider()
        for _, item in ipairs(NS.CampfireDo.Menu() or {}) do root:CreateButton(item[1], item[2]) end
        root:CreateButton(NS.L.SETTINGS, function() NS.Options:Open() end)
        root:CreateButton(NS.L.ABOUT, function() NS.Options:About() end)
    end)
end
