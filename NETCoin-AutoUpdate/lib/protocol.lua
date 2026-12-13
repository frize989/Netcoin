
local P = {
    NAME = "netcoin_v1",
    VERSION = 1,
    modems = {}
}

local V = dofile("netcoin/lib/validation.lua")
local counter = 0

local SIDES = {
    "top",
    "bottom",
    "left",
    "right",
    "front",
    "back"
}

local function makeID()
    counter = counter + 1

    return ("%x-%x-%x"):format(
        os.epoch("utc"),
        os.getComputerID(),
        counter
    )
end

-- Automatically detect and open ALL modems
function P.open()
    P.modems = {}

    for _, side in ipairs(SIDES) do
        if peripheral.getType(side) == "modem" then
            local ok, err = pcall(function()
                if not rednet.isOpen(side) then
                    rednet.open(side)
                end
            end)

            if ok and rednet.isOpen(side) then
                P.modems[#P.modems + 1] = side
                print("[NETCoin] Modem detected: " .. side)
            else
                print("[NETCoin] Modem error: " .. side)
            end
        end
    end

    if #P.modems == 0 then
        return nil, "No modem detected!"
    end

    print("[NETCoin] Opened " .. #P.modems .. " modem(s)")

    return P.modems
end

-- Create request
function P.make(action, payload, session, device)
    return {
        protocol = "NETC",
        version = P.VERSION,
        request_id = makeID(),
        action = action,
        payload = payload or {},
        session = session,
        device = device or "desktop"
    }
end

-- Send request and wait for response
function P.send(server, action, payload, session, device, timeout)
    local message = P.make(
        action,
        payload,
        session,
        device
    )

    rednet.send(server, message, P.NAME)

    local timer = os.startTimer(timeout or 10)

    while true do
        local event, a, b, c = os.pullEvent()

        if event == "rednet_message" then
            local sender = a
            local response = b
            local protocol = c

            if sender == server
                and protocol == P.NAME
                and type(response) == "table"
                and response.request_id == message.request_id then

                return response
            end

        elseif event == "timer" and a == timer then
            return nil, "Server timeout"
        end
    end
end

-- Server response
function P.reply(target, requestID, success, payload, err)
    rednet.send(target, {
        protocol = "NETC",
        version = P.VERSION,
        request_id = requestID,
        success = success == true,
        payload = payload or {},
        error = err
    }, P.NAME)
end

-- Validate incoming message
function P.valid(message)
    return V.request(message)
end

return P
