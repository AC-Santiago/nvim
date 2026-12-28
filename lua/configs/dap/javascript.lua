local dap = require("dap")

for _, adapter in ipairs({ "pwa-node", "pwa-chrome", "node-terminal" }) do
    dap.adapters[adapter] = function(on_adapter)
        local command = require("utils.dap_command")("javascript")
        if command then
            on_adapter({
                type = "server",
                host = "localhost",
                port = "${port}",
                executable = { command = command, args = { "${port}" } },
            })
        end
    end
end

local browser = vim.iter({
    "/usr/bin/google-chrome-stable",
    "/usr/bin/google-chrome",
    "/usr/bin/chromium-browser",
    "/usr/bin/chromium",
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
    "/Applications/Chromium.app/Contents/MacOS/Chromium",
}):find(function(path)
    return vim.fn.executable(path) == 1
end) or "google-chrome"

local function ask(prompt, default)
    return function()
        return vim.fn.input(prompt, default)
    end
end

local function node(name, options)
    return vim.tbl_extend("force", {
        type = "pwa-node",
        request = "launch",
        name = name,
        cwd = "${workspaceFolder}",
        sourceMaps = true,
        skipFiles = { "<node_internals>/**" },
    }, options)
end

local function jest(name)
    return node(name, {
        runtimeExecutable = "node",
        runtimeArgs = { "./node_modules/jest/bin/jest.js", "--runInBand", "--no-cache", "--watchAll=false" },
        rootPath = "${workspaceFolder}",
        console = "integratedTerminal",
        internalConsoleOptions = "neverOpen",
        skipFiles = { "<node_internals>/**", "node_modules/**" },
    })
end

local function chrome(name, url, flags)
    return {
        type = "pwa-chrome",
        request = "launch",
        name = name,
        url = url,
        webRoot = "${workspaceFolder}/src",
        sourceMaps = true,
        userDataDir = false,
        runtimeExecutable = browser,
        runtimeArgs = vim.list_extend({ "--remote-debugging-port=9222" }, flags or { "--disable-web-security" }),
    }
end

local scripts = {
    node("🚀 Launch Current File", {
        program = "${file}",
        protocol = "inspector",
        console = "integratedTerminal",
        internalConsoleOptions = "neverOpen",
    }),
    node("🔧 Launch with Arguments", {
        program = "${file}",
        args = function()
            return require("dap.utils").splitstr(vim.fn.input("Arguments: "))
        end,
        protocol = "inspector",
        console = "integratedTerminal",
    }),
    jest("🧪 Jest Tests"),
    node("📦 npm script", {
        runtimeExecutable = "npm",
        runtimeArgs = { "run-script", ask("Script name: ") },
        console = "integratedTerminal",
    }),
    node("🔗 Attach to Node Process", {
        request = "attach",
        processId = require("dap.utils").pick_process,
        protocol = "inspector",
    }),
    {
        type = "pwa-node",
        request = "attach",
        name = "🔗 Attach by Port",
        address = "localhost",
        port = function()
            return tonumber(vim.fn.input("Port: ", "9229"))
        end,
        localRoot = "${workspaceFolder}",
        remoteRoot = "${workspaceFolder}",
        sourceMaps = true,
        skipFiles = { "<node_internals>/**" },
        protocol = "inspector",
    },
}

local react = {
    chrome(
        "🌐 Launch React App",
        ask("App URL: ", "http://localhost:3000"),
        { "--no-first-run", "--no-default-browser-check", "--disable-web-security" }
    ),
    {
        type = "pwa-chrome",
        request = "attach",
        name = "🔗 Attach to Chrome",
        port = 9222,
        webRoot = "${workspaceFolder}",
        sourceMaps = true,
        trace = true,
        url = "http://localhost:*",
        pathMapping = { ["/"] = "${workspaceFolder}" },
    },
    chrome(
        "🚀 Launch Dev Server",
        "http://localhost:3000",
        { "--disable-web-security", "--disable-features=VizDisplayCompositor" }
    ),
    node("🔥 Next.js Dev Server", {
        runtimeExecutable = "npm",
        runtimeArgs = { "run", "dev" },
        port = 9229,
        skipFiles = { "<node_internals>/**", ".next/**" },
        console = "integratedTerminal",
        env = { NODE_OPTIONS = "--inspect" },
    }),
    jest("🧪 React Jest Tests"),
    chrome("⚡ Vite Dev Server", "http://localhost:5173"),
}

dap.configurations.javascript = scripts
dap.configurations.typescript = scripts
dap.configurations.javascriptreact = react
dap.configurations.typescriptreact = react
dap.configurations.vue = {
    chrome("🔷 Launch Vue App", ask("Vue App URL: ", "http://localhost:8080")),
    chrome("🔷 Vue with Vite", "http://localhost:5173"),
}
dap.configurations.svelte = {
    chrome("🧡 Launch Svelte App", ask("Svelte App URL: ", "http://localhost:5000")),
    chrome("🧡 Svelte with Vite", "http://localhost:5173"),
}
