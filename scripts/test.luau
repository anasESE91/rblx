-- Lance tous les fichiers tests/*.spec.luau.
-- Chaque fichier renvoie une table { ["nom du test"] = fonction }.

local fs = require("@lune/fs")
local process = require("@lune/process")

local files = {}
for _, file in fs.readDir("tests") do
	if string.match(file, "%.spec%.luau$") then
		table.insert(files, file)
	end
end
table.sort(files)

local passed, failed = 0, 0
for _, file in files do
	local moduleName = string.gsub(file, "%.luau$", "")
	local cases = (require)("../tests/" .. moduleName)

	local names = {}
	for name in cases do
		table.insert(names, name)
	end
	table.sort(names)

	for _, name in names do
		local ok, err = pcall(cases[name])
		if ok then
			passed += 1
			print(`  ok     {moduleName} : {name}`)
		else
			failed += 1
			print(`  ÉCHEC  {moduleName} : {name}\n         {err}`)
		end
	end
end

print(`\n{passed} réussi(s), {failed} échec(s)`)
-- Aucun test trouvé est aussi une erreur : la CI ne doit pas passer à vide.
process.exit(if failed > 0 or passed == 0 then 1 else 0)
