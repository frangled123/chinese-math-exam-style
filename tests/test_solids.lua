-- SPDX-License-Identifier: MIT
-- Run with texlua tests/test_solids.lua. Uses the installed TeX Live matrices.
kpse.set_program_name("luatex")
local function load_tex_module(name)
    local path = assert(kpse.find_file(name .. ".lua", "lua"), "Missing " .. name)
    return dofile(path)
end
Vector = load_tex_module("lua-tikz3dtools-vector")
Matrix = load_tex_module("lua-tikz3dtools-matrix")
Vector:_set_matrix_class(Matrix)
Matrix:_set_vector_class(Vector)

local directory = arg[0]:match("^(.*[/\\])") or "./"
local renderer = dofile(directory .. "../skills/chinese-math-exam-style/assets/lua/tikz3d-hidden-lines.lua")
local output = {}
tex.sprint = function(line) output[#output + 1] = line end

local function close(actual, expected)
    assert(math.abs(actual - expected) < 2e-6,
        ("expected %.8f, got %.8f"):format(expected, actual))
end

-- Capture the public renderer's TikZ paths for the marked edge, then check the
-- projected ends of all visible/hidden intervals in order along the x axis.
local function verify_edge(left, first, last, right)
    local pieces = {}
    for _, path in ipairs(output) do
        local style, x1, x2 = path:match("^\\draw%[(probe%-%a+)%] %(([-%.%d]+),[^)]+%) %-%- %(([-%.%d]+),")
        if style then
            pieces[#pieces + 1] = {style, tonumber(x1), tonumber(x2)}
        end
    end
    table.sort(pieces, function(a, b) return a[2] < b[2] end)
    assert(#pieces == 3, "expected three intervals; got " .. #pieces)
    local bounds = {left, first, last, right}
    for i, piece in ipairs(pieces) do
        assert(piece[1] == (i == 2 and "probe-hidden" or "probe-visible"))
        close(piece[2], bounds[i])
        close(piece[3], bounds[i + 1])
    end
    output = {}
end

-- A unit positive y retreat in cabinet view shifts each screen coordinate by k.
local k = 0.5 / math.sqrt(2)
local scene = renderer.begin_scene{view="oblique", recede_angle=45, recede_scale=0.5,
    geometry_epsilon=1e-5}
renderer.add_vertex("A", {0,0,-1})
renderer.add_vertex("B", {1,0,-1})
renderer.add_vertex("C", {1,0,1})
renderer.add_vertex("D", {0,0,1})
renderer.add_face({"A","B","C","D"})
renderer.add_vertex("L", {-1,1,0})
renderer.add_vertex("R", {2,1,0})
renderer.add_edge("L", "R", "probe-visible", "probe-hidden")
renderer.render()
verify_edge(-1 + k, 0, 1, 2 + k)
close(scene.vertices.L.projected.y, k)

-- The tangent at (x,y) of an ellipse with semiaxes a,b goes through (0,H)
-- exactly when y=b²/H. This check does not use the renderer's tangent formula.
local radius, height = 2.15, 3.35
for _, angle in ipairs({8, 22, 42}) do
    scene = renderer.begin_scene{view="orthographic", azimuth=115, elevation=angle, roll=0}
    local solid = renderer.add_revolved_solid{z_top=height, radius_bottom=radius, radius_top=0,
        silhouette_visible_style="outline-visible", silhouette_hidden_style="outline-hidden"}
    renderer.render()
    local elevation = math.rad(angle)
    local minor = radius * math.sin(elevation)
    local tip = height * math.cos(elevation)
    local expected_y = minor * minor / tip
    local expected_x = radius * math.sqrt(1 - (expected_y / minor)^2)
    local a = scene.vertices[solid.left_bottom_name].projected
    local b = scene.vertices[solid.right_bottom_name].projected
    close(a.x, -expected_x)
    close(b.x, expected_x)
    close(a.y, expected_y)
    close(b.y, expected_y)
    local visible = 0
    for _, path in ipairs(output) do
        assert(not path:find("outline-hidden", 1, true), "convex cone hides its own silhouette")
        if path:find("outline-visible", 1, true) then visible = visible + 1 end
    end
    assert(visible == 2, "expected two uninterrupted generators")
    output = {}
end

-- Another object can conceal a true silhouette, even though the cone cannot.
renderer.begin_scene{view="orthographic", azimuth=90, elevation=0, roll=0}
renderer.add_revolved_solid{radius_bottom=1, radius_top=0, z_top=2,
    silhouette_hidden_style="other-hidden"}
renderer.add_vertex("A", {-0.9,2,0.8})
renderer.add_vertex("B", {-0.1,2,0.8})
renderer.add_vertex("C", {-0.1,2,1.2})
renderer.add_vertex("D", {-0.9,2,1.2})
renderer.add_face({"A", "B", "C", "D"}, "", false, true)
renderer.render()
local concealed = 0
for _, path in ipairs(output) do
    if path:find("other-hidden", 1, true) then concealed = concealed + 1 end
end
assert(concealed == 1, "expected one generator interval behind the foreground face")
output = {}

-- Looking down a closed cylinder, a line below it crosses behind the end disks.
renderer.begin_scene{view="orthographic", azimuth=90, elevation=90, roll=0}
local cylinder = renderer.add_revolved_solid{radius_bottom=1, radius_top=1, z_top=2}
assert(cylinder.left_angle == nil and cylinder.right_angle == nil)
renderer.add_vertex("L", {-2,0,-1})
renderer.add_vertex("R", {2,0,-1})
renderer.add_edge("L", "R", "probe-visible", "probe-hidden")
renderer.render()
verify_edge(-2, -1, 1, 2)

-- This sectioned cone formerly emitted seven single-point strokes at the
-- apparent tangencies and apex. Check the actual TikZ output for false slivers.
renderer.begin_scene{view="orthographic", azimuth=115, elevation=23, roll=0, scale=0.78}
renderer.add_revolved_solid{z_top=5, radius_bottom=3, radius_top=0, samples=144}
renderer.add_parametric_curve("return {1.2*cos(u),1.2*sin(u),3}",
    {u_min=0, u_max=2*math.pi, samples=144, closed=true})
renderer.add_vertex("S", {0,0,5})
renderer.add_vertex("O", {0,0,0})
renderer.add_edge("S", "O")
renderer.render()
for _, path in ipairs(output) do
    if path:match("^\\draw") then
        local x0, y0, extent
        for x, y in path:gmatch("%(([-%.%d]+),([-%.%d]+)%)") do
            x, y = tonumber(x), tonumber(y)
            x0, y0 = x0 or x, y0 or y
            extent = math.max(extent or 0, math.abs(x - x0), math.abs(y - y0))
        end
        assert(extent and extent > 1e-5, "spurious stroke at cone contact: " .. path)
    end
end
output = {}

-- Looking straight along an edge collapses it to one point. Its two anchors
-- remain usable. A neighboring genuinely short segment must still be stroked.
renderer.begin_scene{view="custom", screen_x="1,0,0", screen_y="0,0,1", depth_vector="0,1,0"}
renderer.add_vertex("A", {0,0,0})
renderer.add_vertex("B", {0,2,0})
renderer.add_vertex("C", {0.0002,2,0})
renderer.add_edge("A", "B", "end-on")
renderer.add_edge("B", "C", "short")
renderer.render()
local text = table.concat(output, "\n")
assert(not text:find("\\draw[end-on]", 1, true))
assert(text:find("\\draw[short]", 1, true))
assert(text:find("\\coordinate (hl-A)", 1, true) and text:find("\\coordinate (hl-B)", 1, true))
print("Passed: projections, occlusion intervals, tangencies, end disks and degenerate strokes.")
