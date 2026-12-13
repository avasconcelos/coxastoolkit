local _, ns = ...

-- The English text is the key; a missing translation shows it.
local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

if GetLocale() ~= "ptBR" then return end

-- the collection
L["The book of recipes, reagents and where they drop, in item tooltips."] = "O livro de receitas, reagentes e de onde caem, nas dicas dos itens."
L["What every character keeps in the bank and in the bags, from anywhere."] = "O que cada personagem guarda no banco e nas bolsas, de qualquer lugar."
L["%s isn't loaded: /coxa shows the collection."] = "%s não está carregado: /coxa mostra a coleção."
L["%s isn't installed: /coxa shows the collection."] = "%s não está instalado: /coxa mostra a coleção."
L["%s doesn't answer to %s any more."] = "%s não responde mais a %s."
L["The options can't be opened in combat."] = "As opções não podem ser abertas em combate."

-- the window
L["The collection:"] = "A coleção:"
L["Not installed"] = "Não instalado"
L["On"] = "Ligado"
L["Off"] = "Desligado"
L["Turns off on the next /reload"] = "Desliga no próximo /reload"
L["Turns on on the next /reload"] = "Liga no próximo /reload"
L["Not loaded: %s"] = "Não carregado: %s"
L["Open"] = "Abrir"
L["Options"] = "Opções"
L["On for this character"] = "Ligado neste personagem"
L["Takes effect on the next /reload."] = "Vale a partir do próximo /reload."
L["The game didn't let %s be turned on or off."] = "O jogo não deixou ligar ou desligar %s."
L["Command: %s"] = "Comando: %s"
L["Install it with the CurseForge app"] = "Instale pelo app do CurseForge"
L["Not installed: in the CurseForge app, search for its name, or find it among Coxa's Toolkit's optional addons."] = "Não instalado: no app do CurseForge, procure pelo nome, ou veja nos addons opcionais do Coxa's Toolkit."
L["Reload"] = "Recarregar"
L["Changes take effect on the next /reload."] = "As mudanças valem no próximo /reload."

-- the minimap button and commands
L["Click: the collection"] = "Clique: a coleção"
L["Left-click: the collection's addons"] = "Clique esquerdo: os add-ons da coleção"
L["Right-click: the collection"] = "Clique direito: a coleção"
L["Left-click: open"] = "Clique esquerdo: abrir"
L["Right-click: options"] = "Clique direito: opções"
L["None of the collection's addons is on: /coxa shows the collection."] = "Nenhum add-on da coleção está ligado: /coxa mostra a coleção."
L["group the collection's minimap buttons into the toolkit's, or not"] = "junta os botões de minimapa da coleção no do toolkit, ou não"
L["The collection's minimap buttons are in the toolkit's bar."] = "Os botões de minimapa da coleção estão na barra do toolkit."
L["The collection's minimap buttons are back on the minimap."] = "Os botões de minimapa da coleção voltaram ao minimapa."
L["the collection:"] = "a coleção:"
L["commands:"] = "comandos:"
L["the collection's window"] = "a janela da coleção"
L["the collection in the chat"] = "a coleção no chat"
L["show or hide the minimap button"] = "mostra ou esconde o botão do minimapa"
L["the same as the addon's own command"] = "o mesmo que o comando do próprio add-on"
L["on"] = "ligado"
L["off"] = "desligado"
L["not installed"] = "não instalado"
L["on after /reload"] = "liga após /reload"
L["off after /reload"] = "desliga após /reload"
