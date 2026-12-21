-- /native_documents: the resource's own command, for integrators checking what is
-- on screen
--   /native_documents state   prints the document's owner, kind and prop

local Util <const> = NativeLib.Util
local Document <const> = NativeDocuments.Document

RegisterCommand("native_documents", function(_, arguments)
    if arguments[1] ~= "state" then
        Util.Log("Usage: /native_documents state")
        return
    end

    local current = Document.current
    if not current then
        Util.Log("No document is open.")
        return
    end

    Util.Log("The document on screen:", {
        { "Owner", current.owner },
        { "Document", current.id },
        { "Kind", current.kind },
        { "Prop", tostring(current.object or "-") },
        { "Reading", tostring(current.read) },
        { "Held", tostring(current.held == true) },
        { "Shown", tostring(current.shown == true) },
        { "Closing", current.closeReason or "no" },
    })
end, false)
