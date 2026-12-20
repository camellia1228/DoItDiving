local Currency = require(script.Currency)
local Lobby = require(script.Lobby)
local PlotService = require(script.PlotService)
local Sea = require(script.Sea)
local TeleportService = require(script.TeleportService)

Currency.start()
local lobby = Lobby.build()
PlotService.start(lobby:WaitForChild("Plots") :: Folder)
TeleportService.start()

-- 바다 지형은 무거워서 로비가 뜬 뒤 따로 만든다
task.spawn(Sea.build)
