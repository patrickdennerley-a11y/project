--[[
	Signal - A lightweight event system for Luau
	Follows OOP pattern for clean event handling
]]

local Signal = {}
Signal.__index = Signal

export type Connection = {
	Disconnect: (self: Connection) -> (),
	Connected: boolean,
}

export type Signal<T...> = {
	Fire: (self: Signal<T...>, T...) -> (),
	Connect: (self: Signal<T...>, callback: (T...) -> ()) -> Connection,
	Once: (self: Signal<T...>, callback: (T...) -> ()) -> Connection,
	Wait: (self: Signal<T...>) -> T...,
	Destroy: (self: Signal<T...>) -> (),
}

function Signal.new<T...>(): Signal<T...>
	local self = setmetatable({}, Signal)
	self._connections = {}
	self._waitingThreads = {}
	return self
end

function Signal:Connect(callback: (...any) -> ()): Connection
	local connection = {
		Connected = true,
		_callback = callback,
		_signal = self,
	}

	function connection:Disconnect()
		if not self.Connected then return end
		self.Connected = false

		local connections = self._signal._connections
		local index = table.find(connections, self)
		if index then
			table.remove(connections, index)
		end
	end

	table.insert(self._connections, connection)
	return connection
end

function Signal:Once(callback: (...any) -> ()): Connection
	local connection
	connection = self:Connect(function(...)
		connection:Disconnect()
		callback(...)
	end)
	return connection
end

function Signal:Fire(...: any)
	for _, connection in self._connections do
		if connection.Connected then
			task.spawn(connection._callback, ...)
		end
	end

	for _, thread in self._waitingThreads do
		task.spawn(thread, ...)
	end
	table.clear(self._waitingThreads)
end

function Signal:Wait(): ...any
	local thread = coroutine.running()
	table.insert(self._waitingThreads, thread)
	return coroutine.yield()
end

function Signal:Destroy()
	for _, connection in self._connections do
		connection.Connected = false
	end
	table.clear(self._connections)
	table.clear(self._waitingThreads)
end

return Signal
