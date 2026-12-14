local agy_except = {
  "acp", "agent", "agents", "changelog", "conversations", "help", "install",
  "login", "logout", "mcp", "mic-serve", "models", "plugin", "plugins",
  "remote-control", "update", "usage",
}

local agy_flags = {
  ["--add-dir"] = { "keep", values = 1 },
  ["--agent"] = { "keep", values = 1 },
  ["--dangerously-skip-permissions"] = "keep",
  ["--effort"] = { "keep", values = 1 },
  ["-i"] = { "drop", values = 1 },
  ["--log-file"] = { "keep", values = 1 },
  ["--mode"] = { "keep", values = 1 },
  ["--model"] = { "keep", values = 1 },
  ["--new-project"] = "drop",
  ["--project"] = { "keep", values = 1 },
  ["--prompt-interactive"] = { "drop", values = 1 },
  ["--remote-agent"] = "keep",
  ["--remote-control"] = "keep",
  ["--sandbox"] = "keep",
  ["--settings"] = { "keep", values = 1 },
}

local agy_env = {
  ["AGY_CLI_DISABLE_AUTO_UPDATE"] = "keep",
}

local function merge_flags(extra)
  local out = {}
  for k, v in pairs(agy_flags) do out[k] = v end
  for k, v in pairs(extra) do out[k] = v end
  return out
end

local function find_homebrew_agy()
  if not io or not io.open then return nil end
  local candidates = {}
  local prefix = os and os.getenv and os.getenv("HOMEBREW_PREFIX")
  if prefix and prefix ~= "" then
    candidates[#candidates + 1] = prefix .. "/bin/agy"
  end
  candidates[#candidates + 1] = "/opt/homebrew/bin/agy"
  candidates[#candidates + 1] = "/usr/local/bin/agy"
  for _, wrapper in ipairs(candidates) do
    local f = io.open(wrapper, "r")
    if f then
      local head = f:read(512)
      f:close()
      if head and head:sub(1, 2) == "#!" then
        local target = head:match('exec%s+"(/[^"\r\n]+/antigravity)"')
          or head:match("exec%s+'(/[^'\r\n]+/antigravity)'")
        if target then
          local tf = io.open(target, "r")
          if tf then
            tf:close()
            return target
          end
        end
      end
    end
  end
  return nil
end

local function register_agy_rules(rule_prefix, prog)
  -- Trust OSC 7577 reports and detect already-resumed `agy --resume <uuid>` across restarts.
  rex.set("resume.trust." .. rule_prefix, {
    command = { prog, { "--resume", "--conversation", "-r" }, rex.match.uuid },
    except = agy_except,
    env = agy_env,
    flags = merge_flags({
      ["-c"] = "drop",
      ["--continue"] = "drop",
      ["--conversation"] = { "drop", values = "optional" },
      ["-r"] = { "drop", values = "optional" },
      ["--resume"] = { "drop", values = "optional" },
    }),
    detect = true,
  })

  -- Detect fresh interactive `agy` (and `-c/--continue`) before OSC 7577 is reported.
  rex.set("resume.trust." .. rule_prefix .. "_new", {
    command = { prog },
    except = agy_except,
    env = agy_env,
    flags = merge_flags({ ["-c"] = "keep", ["--continue"] = "keep" }),
    detect = true,
  })
end

register_agy_rules("agy", "agy")

local homebrew_agy = find_homebrew_agy()
if homebrew_agy then
  register_agy_rules("agy_homebrew", homebrew_agy)
end
