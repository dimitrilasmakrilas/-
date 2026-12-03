
local HttpService = cloneref and cloneref(game:GetService("HttpService")) or game:GetService("HttpService")

local function library(name)
    local config_path = Root .. "/data.json"

    local ok, content = pcall(readfile, config_path)

    if not ok then
        error("Executor Tester V4: Failed to load library config | " .. tostring(content), 0)
    end

    local config = HttpService:JSONDecode(content)
    local entry = config[name]

    if not entry or type(entry.file_name) ~= "string" then
        error("Executor Tester V4: Library not found: " .. tostring(name), 0)
    end

    local filename = entry.file_name
    local file_path = Root .. "/" .. filename

    local read_ok, lib_lua = pcall(readfile, file_path)

    if not read_ok then
        error("Executor Tester V4: Failed to read library '" .. name .. "' | " .. tostring(lib_lua), 0)
    end

    local fn, compile_error = loadstring(lib_lua)

    if not fn then
        error("Executor Tester V4: Failed to compile library '" .. name .. "' | " .. tostring(compile_error), 0)
    end

    local load_ok, lib = pcall(fn)

    if not load_ok then
        error("Executor Tester V4: Library runtime error '" .. name .. "' | " .. tostring(lib), 0)
    end

    return lib
end

local test_lib = library("tests")
local ui_lib = library("fluent")

