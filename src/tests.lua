
-- // Services
local HttpService = cloneref and cloneref(game:GetService("HttpService")) or game:GetService("HttpService")

-- // Constants
local Repo_Base = "https://raw.githubusercontent.com/0x680/-/refs/heads/main"
local Root = "Executor_Tester"
local Tests = Root .. "/Tests"
local Installed_File = Tests .. "/installed.json"

-- // Utilities
local function fetch(url)
    return game:HttpGet(url)
end

local function decode_json(content, context)
    local ok, result = pcall(HttpService.JSONDecode, HttpService, content)

    if not ok then
        error("Executor Tester V4: Failed to decode " .. context .. " | " .. tostring(result), 0)
    end

    return result
end

local function ensure_folder(path)
    if not isfolder(path) then
        makefolder(path)
    end
end

local function library(name)
    local config_path = Root .. "/data.json"

    local ok, content = pcall(readfile, config_path)

    if not ok then
        error("Executor Tester V4: Failed to load library config | " .. tostring(content), 0)
    end

    local config = decode_json(content, "library config")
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

ensure_folder(Root)
ensure_folder(Tests)

if not isfile(Installed_File) then
    writefile(Installed_File, "{}")
end

local own_config = decode_json(readfile(Installed_File), "installed tests config")

local fetch_ok, server_content = pcall(fetch, Repo_Base .. "/tests/config.json")

if not fetch_ok then
    error("Executor Tester V4: Failed to fetch test configuration | " .. tostring(server_content), 0)
end

local server_config = decode_json(server_content, "server test config")

for _, entry in ipairs(server_config) do
    local slug = entry.slug

    if type(slug) ~= "string" then
        warn("Executor Tester V4: Invalid test slug")
        continue
    end
    local test_folder = Tests .. "/" .. slug

    ensure_folder(test_folder)

    local own_entry = own_config[slug]
    if type(own_entry) ~= "table" then
        own_entry = { versions = {} }

        own_config[slug] = own_entry
    end

    own_entry.versions = own_entry.versions or {}

    for _, version in ipairs(entry.versions or {}) do
        local source = entry.source and entry.source[version]

        if type(source) ~= "string" then
            warn("Executor Tester V4: Missing source for " .. slug .. " (" .. tostring(version) .. ")")
            continue
        end

        local own_version = own_entry.versions[version]

        if own_version and own_version.file_version == entry.file_version and isfile(test_folder .. "/" .. version .. ".lua") then
            continue
        end

        local download_ok, file_content = pcall(fetch, Repo_Base .. "/" .. source)

        if not download_ok then
            warn("Executor Tester V4: Failed to download " .. slug .. " (" .. version .. ") | " .. tostring(file_content))
            continue
        end

        local filename = test_folder .. "/" .. version .. ".lua"

        local write_ok, write_error = pcall(writefile, filename, file_content)

        if not write_ok then
            warn("Executor Tester V4: Failed to write " .. filename .. " | " .. tostring(write_error))
            continue
        end

        own_entry.versions[version] = { file_version = entry.file_version }
    end
end

local save_ok, save_error = pcall(writefile, Installed_File, HttpService:JSONEncode(own_config))
if not save_ok then warn("Executor Tester V4: Failed to save installation database | " .. tostring(save_error)) end

return server_content