--!strict
--[[
	Signal.luau
	Lightweight synchronous event signal for decoupled module communication.
]]

export type Connection = {
	Connected: boolean,
	Disconnect: (self: Connection) -> (),
}

export type Signal<T...> = {
	Connect: (self: Signal<T...>, fn: (T...) -> ()) -> Connection,
	Fire: (self: Signal<T...>, T...) -> (),
	Destroy: (self: Signal<T...>) -> (),
}

local Signal = {}
Signal.__index = Signal

function Signal.new(): any
	local self = setmetatable({
		_listeners = {} :: { [any]: (...any) -> () },
	}, Signal)
	return self
end

function Signal:Connect(fn: (...any) -> ()): Connection
	local token = {}
	self._listeners[token] = fn
	local conn: Connection = {
		Connected = true,
		Disconnect = function(c)
			if c.Connected then
				c.Connected = false
				self._listeners[token] = nil
			end
		end,
	}
	return conn
end

function Signal:Fire(...: any)
	for _, fn in pairs(self._listeners) do
		fn(...)
	end
end

function Signal:Destroy()
	table.clear(self._listeners)
end

return Signal
