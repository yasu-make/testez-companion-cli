local RunService = game:GetService("RunService")

if RunService:IsRunning() then
	return
end

local HttpService = game:GetService("HttpService")
local LogService = game:GetService("LogService")

local extractUsefulKeys = require(script.Parent.extractUsefulKeys)
local hotReload = require(script.Parent.hotReload)
local unwrapPath = require(script.Parent.unwrapPath)

local function log(printingFunction, message)
	printingFunction("[TestEZ Companion] " .. message)
end

-- Modified 2026-12-24: use localhost and report unexpected HTTP failures once.
local BASE_URL = "http://localhost:28859"
local warned = {}

local function request(path, options)
	options.Url = BASE_URL .. path
	local ok, response = pcall(HttpService.RequestAsync, HttpService, options)
	local message
	if ok then
		if response.StatusCode == 200 then
			return response
		end
		-- The CLI acknowledges unselected places this way, including during --list.
		if path == "/poll" and response.StatusCode == 403 then
			return nil
		end
		message = ("HTTP %s %s"):format(tostring(response.StatusCode), tostring(response.StatusMessage))
	else
		message = tostring(response)
		local lower = message:lower()
		-- Studio keeps polling between CLI runs.
		if lower:find("connectfail", 1, true)
			or lower:find("connection refused", 1, true)
			or lower:find("failed to connect", 1, true)
			or lower:find("couldn't connect", 1, true)
		then
			return nil
		end
	end

	if not warned[message] then
		warned[message] = true
		log(warn, path .. " failed: " .. message)
	end
	return nil
end

local PlaceId = tostring(game.PlaceId)
local PlaceName = game.Name
local PlaceGUID = HttpService:GenerateGUID(false)

local identifierHeaders = {
	["place-id"] = PlaceId,
	["place-name"] = PlaceName,
	["place-guid"] = PlaceGUID,
}

local reporter = {
	report = function(results, caughtFromTestEZ)
		local Headers = {
			["Content-Type"] = "application/json",
			["place-guid"] = PlaceGUID,
		}
		if caughtFromTestEZ then
			Headers["caught-testez-error"] = "true"
		end

		request("/results", {
			Method = "POST",
			Headers = Headers,
			Body = HttpService:JSONEncode(extractUsefulKeys(results)),
		})
	end,
}

local logServiceConnection

local POLLING_INTERVAL = 0.7

while true do
	local serverResponse = request("/poll", {
		Method = "GET",
		Headers = identifierHeaders,
	})

	if serverResponse then
		local config = HttpService:JSONDecode(serverResponse.Body)
		local roots = {}

		for _, rootPath in ipairs(config.testRoots) do
			local unwrapped = unwrapPath(rootPath)

			if unwrapped then
				table.insert(roots, unwrapped)
			else
				log(
					warn,
					'Could not resolve test root "'
						.. rootPath
						.. '" (the instance could not be found in the DataModel).'
				)
			end
		end

		LogService:ClearOutput()
		logServiceConnection = LogService.MessageOut:Connect(function(message, messageType)
			request("/logs", {
				Method = "POST",
				Body = HttpService:JSONEncode({
					message = message,
					messageType = messageType.Value,
				}),
				Headers = {
					["Content-Type"] = "application/json",
				},
			})
		end)
		hotReload.flush()
		local TestEZ = hotReload.require(script.Parent.TestEZ)
		local testsOk, runnerError =
			pcall(TestEZ.TestBootstrap.run, TestEZ.TestBootstrap, roots, reporter, config.testExtraOptions)
		if not testsOk then
			log(warn, "Caught an error from TestEZ:")
			print(runnerError)
		end

		logServiceConnection:Disconnect()
		logServiceConnection = nil

		if not testsOk then
			reporter.report({
				children = {},
				errors = { runnerError },
				failureCount = 1,
				skippedCount = 0,
				successCount = 0,
			}, true)
		end
	end

	task.wait(POLLING_INTERVAL)
end
