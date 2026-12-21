-- Runs other processes: each test file for tests/run.lua, and the repo's
-- command line tools for the tests that check them

local Process = {}

Process.IS_WINDOWS = package.config:sub(1, 1) == "\\"

--- Quotes an argument for the shell io.popen runs.
---@param text string The argument.
---@return string quoted
function Process.Quote(text)
    if Process.IS_WINDOWS then return '"' .. text:gsub('"', '\\"') .. '"' end
    return "'" .. text:gsub("'", "'\\''") .. "'"
end

--- Gets the Lua interpreter this process runs in.
---@return string interpreter
function Process.GetInterpreter()
    local first = 0
    while arg[first - 1] do
        first = first - 1
    end

    return arg[first]
end

--- Runs a command with its arguments quoted, stderr joined to stdout.
---@param arguments string[] The program and its arguments.
---@param onLine fun(line: string)? Called with each output line as it comes.
---@return boolean passed Whether the command exited with 0.
---@return string[] lines The output lines.
function Process.Run(arguments, onLine)
    local parts = {}
    for _, argument in ipairs(arguments) do
        parts[#parts + 1] = Process.Quote(argument)
    end

    -- cmd.exe drops the outer quotes of a command line that starts with one
    local command = table.concat(parts, " ") .. " 2>&1"
    if Process.IS_WINDOWS then
        command = '"' .. command .. '"'
    end

    local lines = {}
    local pipe = assert(io.popen(command))
    for line in pipe:lines() do
        lines[#lines + 1] = line
        if onLine then
            onLine(line)
        end
    end

    return pipe:close() == true, lines
end

--- Runs a Lua script with the interpreter this process runs in.
---@param script string The script's path.
---@param ... string The script's arguments.
---@return boolean passed Whether the script exited with 0.
---@return string[] lines The output lines.
function Process.RunLua(script, ...)
    return Process.Run({ Process.GetInterpreter(), script, ... })
end

return Process
