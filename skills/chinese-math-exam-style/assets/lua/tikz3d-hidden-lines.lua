-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 Fred Cheung
-- Adapted from Fred Cheung's NHSML hidden-line extension.
-- Automatic hidden-line segmentation for lua-tikz3dtools/TikZ.
--
-- The module expects lua-tikz3dtools to be loaded first.  It uses that
-- package's homogeneous Vector and Matrix classes for the 3D-to-view
-- transformation, then clips every projected edge against the projected
-- triangles of the occluding faces.  Occluded intervals are emitted with a
-- dashed TikZ style and visible intervals with a solid TikZ style.

local HiddenLine3D = {
    _VERSION = "0.3.0",
}

local Vector = rawget(_G, "Vector")
local Matrix = rawget(_G, "Matrix")

assert(type(Vector) == "table" and type(Matrix) == "table",
    "tikz3d-hidden-lines must be loaded after lua-tikz3dtools")

local current_scene = nil

local function fail(message)
    error("tikz3d-hidden-lines: " .. message, 0)
end

local function is_finite(value)
    return type(value) == "number"
        and value == value
        and value ~= math.huge
        and value ~= -math.huge
end

local function trim(value)
    return tostring(value or ""):match("^%s*(.-)%s*$")
end

local function parse_number_list(value, expected, label)
    local result = {}

    if type(value) == "table" then
        for index, entry in ipairs(value) do
            result[index] = tonumber(entry)
        end
    else
        for entry in tostring(value or ""):gmatch("[^,%s]+") do
            result[#result + 1] = tonumber(entry)
        end
    end

    if #result ~= expected then
        fail(("%s must contain exactly %d numbers"):format(label, expected))
    end

    for index, entry in ipairs(result) do
        if not is_finite(entry) then
            fail(("%s entry %d is not a finite number"):format(label, index))
        end
    end

    return result
end

local function parse_names(value, minimum, label)
    local names = {}

    if type(value) == "table" then
        for _, name in ipairs(value) do
            names[#names + 1] = trim(name)
        end
    else
        for name in tostring(value or ""):gmatch("[^,%s]+") do
            names[#names + 1] = trim(name)
        end
    end

    if #names > 1 and names[1] == names[#names] then
        table.remove(names)
    end

    if #names < minimum then
        fail(("%s must contain at least %d vertex names"):format(label, minimum))
    end

    for index, name in ipairs(names) do
        if name == "" then
            fail(("%s contains an empty vertex name at position %d"):format(label, index))
        end
    end

    return names
end

local function degrees(value)
    return value * math.pi / 180
end

local function dot3(a, b)
    return a[1] * b[1] + a[2] * b[2] + a[3] * b[3]
end

local function cross3(a, b)
    return {
        a[2] * b[3] - a[3] * b[2],
        a[3] * b[1] - a[1] * b[3],
        a[1] * b[2] - a[2] * b[1],
    }
end

local function sub3(a, b)
    return {a[1] - b[1], a[2] - b[2], a[3] - b[3]}
end

local function scale3(a, factor)
    return {a[1] * factor, a[2] * factor, a[3] * factor}
end

local function norm3(a)
    return math.sqrt(dot3(a, a))
end

local function determinant3(a, b, c)
    return dot3(a, cross3(b, c))
end

local function make_view_rows(options)
    local view = trim(options.view):lower()
    if view == "" then
        view = "isometric"
    end

    if view == "isometric" or view == "orthographic" then
        local azimuth
        local elevation

        if view == "isometric" then
            azimuth = 45
            elevation = math.deg(math.asin(1 / math.sqrt(3)))
        else
            azimuth = tonumber(options.azimuth) or 45
            elevation = tonumber(options.elevation) or 30
        end

        local roll = tonumber(options.roll) or 0
        local az = degrees(azimuth)
        local el = degrees(elevation)
        local ro = degrees(roll)
        local cos_az, sin_az = math.cos(az), math.sin(az)
        local cos_el, sin_el = math.cos(el), math.sin(el)

        -- d points from the object towards the camera; larger depth is nearer.
        local depth = {cos_el * cos_az, cos_el * sin_az, sin_el}
        local right = {sin_az, -cos_az, 0}
        local up = {-sin_el * cos_az, -sin_el * sin_az, cos_el}

        if math.abs(roll) > 1e-14 then
            local cos_ro, sin_ro = math.cos(ro), math.sin(ro)
            local old_right, old_up = right, up
            right = {
                cos_ro * old_right[1] + sin_ro * old_up[1],
                cos_ro * old_right[2] + sin_ro * old_up[2],
                cos_ro * old_right[3] + sin_ro * old_up[3],
            }
            up = {
                -sin_ro * old_right[1] + cos_ro * old_up[1],
                -sin_ro * old_right[2] + cos_ro * old_up[2],
                -sin_ro * old_right[3] + cos_ro * old_up[3],
            }
        end

        return right, up, depth
    end

    if view == "oblique" or view == "cabinet" then
        local angle = degrees(tonumber(options.recede_angle) or 45)
        local factor = tonumber(options.recede_scale)
        if factor == nil then
            factor = 0.5
        end
        local depth_sign = tonumber(options.depth_sign)
        if depth_sign == nil then
            depth_sign = -1
        end

        -- Front plane: x horizontal and z vertical.  Positive y recedes.
        return
            {1, factor * math.cos(angle), 0},
            {0, factor * math.sin(angle), 1},
            {0, depth_sign, 0}
    end

    if view == "custom" then
        return
            parse_number_list(options.screen_x or "1,0,0", 3, "screen x"),
            parse_number_list(options.screen_y or "0,0,1", 3, "screen y"),
            parse_number_list(options.depth_vector or "0,-1,0", 3, "depth vector")
    end

    fail("unknown view '" .. view .. "'")
end

local function make_view_matrix(options)
    local screen_x, screen_y, depth = make_view_rows(options)
    local scale = tonumber(options.scale) or 1

    if not is_finite(scale) or math.abs(scale) < 1e-14 then
        fail("scale must be a finite non-zero number")
    end

    if math.abs(determinant3(screen_x, screen_y, depth)) < 1e-12 then
        fail("screen x, screen y, and depth vector must form an invertible view transform")
    end

    local transform = Matrix:new{
        Vector:new{screen_x[1] * scale, screen_y[1] * scale, depth[1], 0},
        Vector:new{screen_x[2] * scale, screen_y[2] * scale, depth[2], 0},
        Vector:new{screen_x[3] * scale, screen_y[3] * scale, depth[3], 0},
        Vector:new{0, 0, 0, 1},
    }
    return transform, screen_x, screen_y, depth
end

local function require_scene()
    if current_scene == nil then
        fail("call HiddenLineSetup before adding geometry")
    end
    return current_scene
end

function HiddenLine3D.begin_scene(options)
    options = options or {}

    local transform, screen_x, screen_y, depth = make_view_matrix(options)
    -- A parallel projection ray lies in the nullspace of both screen rows.
    -- Its sign is irrelevant to silhouette equations.
    local projection_ray = cross3(screen_x, screen_y)

    current_scene = {
        transform = transform,
        screen_x = screen_x,
        screen_y = screen_y,
        depth_vector = depth,
        projection_ray = projection_ray,
        vertices = {},
        vertex_order = {},
        faces = {},
        edges = {},
        edge_map = {},
        chains = {},
        generated_counter = 0,
        visible_style = trim(options.visible_style),
        hidden_style = trim(options.hidden_style),
        face_style = trim(options.face_style),
        coordinate_prefix = trim(options.coordinate_prefix),
        geometry_epsilon = tonumber(options.geometry_epsilon) or 1e-8,
        depth_epsilon = tonumber(options.depth_epsilon) or 1e-7,
        parameter_epsilon = tonumber(options.parameter_epsilon) or 1e-9,
    }

    if current_scene.visible_style == "" then
        current_scene.visible_style = "draw=black,line width=0.8pt"
    end
    if current_scene.hidden_style == "" then
        current_scene.hidden_style = "draw=black,densely dashed,line width=0.4pt"
    end
    if current_scene.coordinate_prefix == "" then
        current_scene.coordinate_prefix = "hl-"
    end

    return current_scene
end

function HiddenLine3D.reset()
    current_scene = nil
end

function HiddenLine3D.add_vertex(name, coordinates, internal)
    local scene = require_scene()
    name = trim(name)

    if name == "" then
        fail("vertex name must not be empty")
    end
    if scene.vertices[name] ~= nil then
        fail("duplicate vertex '" .. name .. "'")
    end

    local values = parse_number_list(coordinates, 3, "vertex " .. name)
    local vertex = {
        name = name,
        point = Vector:new{values[1], values[2], values[3], 1},
        internal = internal == true,
    }

    scene.vertices[name] = vertex
    scene.vertex_order[#scene.vertex_order + 1] = vertex
    return vertex
end

local function edge_key(a, b)
    if a < b then
        return a .. "\0" .. b
    end
    return b .. "\0" .. a
end

function HiddenLine3D.add_edge(a, b, visible_style, hidden_style)
    local scene = require_scene()
    a, b = trim(a), trim(b)

    if a == "" or b == "" then
        fail("edge endpoints must not be empty")
    end
    if a == b then
        fail("edge endpoints must be different ('" .. a .. "')")
    end

    local key = edge_key(a, b)
    local existing = scene.edge_map[key]
    if existing ~= nil then
        if trim(visible_style) ~= "" then
            existing.visible_style = trim(visible_style)
        end
        if trim(hidden_style) ~= "" then
            existing.hidden_style = trim(hidden_style)
        end
        return existing
    end

    local edge = {
        a = a,
        b = b,
        visible_style = trim(visible_style),
        hidden_style = trim(hidden_style),
    }
    scene.edges[#scene.edges + 1] = edge
    scene.edge_map[key] = edge
    return edge
end

local function add_chain(scene, edges, closed)
    if #edges == 0 then return nil end
    local chain = {edges = edges, closed = closed == true}
    scene.chains[#scene.chains + 1] = chain
    for _, edge in ipairs(edges) do
        edge.in_chain = true
    end
    return chain
end

function HiddenLine3D.add_face(names, style, draw_boundary, occludes)
    local scene = require_scene()
    local parsed = parse_names(names, 3, "face")
    local vertex_set = {}

    for _, name in ipairs(parsed) do
        if vertex_set[name] then
            fail("face repeats vertex '" .. name .. "'")
        end
        vertex_set[name] = true
    end

    local face = {
        names = parsed,
        vertex_set = vertex_set,
        style = trim(style),
        occludes = occludes ~= false,
    }
    scene.faces[#scene.faces + 1] = face

    if draw_boundary ~= false then
        for index = 1, #parsed do
            HiddenLine3D.add_edge(parsed[index], parsed[index % #parsed + 1])
        end
    end

    return face
end

function HiddenLine3D.add_occluder(names, style)
    return HiddenLine3D.add_face(names, style, false, true)
end

local parameter_environment = {
    Vector = Vector,
    math = math,
    pi = math.pi,
    tau = 2 * math.pi,
}
for name, value in pairs(math) do
    if parameter_environment[name] == nil then
        parameter_environment[name] = value
    end
end

local function compile_parametric(source, arguments, label)
    source = trim(source)
    if source == "" then fail(label .. " must not be empty") end
    if not source:match("^return%f[%W]") then
        source = "return " .. source
    end

    local chunk_source = ("return function(%s) %s end"):format(arguments, source)
    local chunk, syntax_error = load(chunk_source, label, "t", parameter_environment)
    if not chunk then
        fail(label .. " has invalid Lua syntax: " .. tostring(syntax_error))
    end

    local ok, fn = pcall(chunk)
    if not ok then fail(label .. " could not be created: " .. tostring(fn)) end
    return fn
end

local function parametric_point(value, label)
    if type(value) ~= "table" then
        fail(label .. " must return a table or lua-tikz3dtools Vector")
    end

    local point = {tonumber(value[1]), tonumber(value[2]), tonumber(value[3])}
    for index, entry in ipairs(point) do
        if not is_finite(entry) then
            fail(("%s returned an invalid coordinate at position %d"):format(label, index))
        end
    end
    return point
end

local function evaluate_parametric(fn, label, ...)
    local ok, value = pcall(fn, ...)
    if not ok then fail(label .. " evaluation failed: " .. tostring(value)) end
    return parametric_point(value, label)
end

local function integer_option(value, fallback, minimum, label)
    local number = tonumber(value)
    if number == nil then number = fallback end
    number = math.floor(number + 0.5)
    if number < minimum then
        fail(("%s must be at least %d"):format(label, minimum))
    end
    return number
end

local function boolean_option(value, fallback)
    if value == nil or value == "" then return fallback end
    if type(value) == "boolean" then return value end
    value = trim(value):lower()
    if value == "true" or value == "yes" or value == "1" then return true end
    if value == "false" or value == "no" or value == "0" then return false end
    fail("boolean option must be true or false, got '" .. value .. "'")
end

local function parameter_values(minimum, maximum, samples, periodic)
    local values = {}
    local denominator = periodic and samples or (samples - 1)
    for index = 0, samples - 1 do
        values[#values + 1] = minimum + (maximum - minimum) * index / denominator
    end
    return values
end

local function generated_prefix(scene, kind)
    scene.generated_counter = scene.generated_counter + 1
    return ("__hl-%s-%d-"):format(kind, scene.generated_counter)
end

local function add_generated_vertex(scene, name, point)
    return HiddenLine3D.add_vertex(name,
        ("%.17g,%.17g,%.17g"):format(point[1], point[2], point[3]), true)
end

local function project_point(scene, point)
    local projected = Vector:new{point[1], point[2], point[3], 1}:multiply(scene.transform)
    return {x = projected[1], y = projected[2], depth = projected[3]}
end

local function triangle_is_nondegenerate(a, b, c, epsilon)
    return norm3(cross3(sub3(b, a), sub3(c, a))) > epsilon
end

function HiddenLine3D.add_parametric_surface(source, options)
    local scene = require_scene()
    options = options or {}
    local fn = compile_parametric(source, "u,v", "parametric surface")
    local u_min = tonumber(options.u_min) or 0
    local u_max = tonumber(options.u_max) or (2 * math.pi)
    local v_min = tonumber(options.v_min) or 0
    local v_max = tonumber(options.v_max) or 1
    local u_samples = integer_option(options.u_samples, 24, 2, "surface u samples")
    local v_samples = integer_option(options.v_samples, 12, 2, "surface v samples")
    local u_periodic = boolean_option(options.u_periodic, false)
    local v_periodic = boolean_option(options.v_periodic, false)
    local draw_mesh = boolean_option(options.draw_mesh, false)
    local style = trim(options.style)
    local mesh_visible_style = trim(options.mesh_visible_style)
    local mesh_hidden_style = trim(options.mesh_hidden_style)

    if not (is_finite(u_min) and is_finite(u_max) and u_min ~= u_max) then
        fail("surface u range must have two distinct finite endpoints")
    end
    if not (is_finite(v_min) and is_finite(v_max) and v_min ~= v_max) then
        fail("surface v range must have two distinct finite endpoints")
    end

    local u_values = options.u_values or parameter_values(u_min, u_max, u_samples, u_periodic)
    u_samples = #u_values
    local v_values = parameter_values(v_min, v_max, v_samples, v_periodic)
    local prefix = generated_prefix(scene, "surface")
    local names, points = {}, {}

    for ui, u in ipairs(u_values) do
        names[ui], points[ui] = {}, {}
        for vi, v in ipairs(v_values) do
            local point = evaluate_parametric(fn, "parametric surface", u, v)
            local name = ("%su%d-v%d"):format(prefix, ui, vi)
            add_generated_vertex(scene, name, point)
            names[ui][vi] = name
            points[ui][vi] = point
        end
    end

    local u_cells = u_periodic and u_samples or (u_samples - 1)
    local v_cells = v_periodic and v_samples or (v_samples - 1)
    local triangle_count = 0

    for ui = 1, u_cells do
        local next_u = ui % u_samples + 1
        for vi = 1, v_cells do
            local next_v = vi % v_samples + 1
            local p00, p10 = points[ui][vi], points[next_u][vi]
            local p11, p01 = points[next_u][next_v], points[ui][next_v]

            if triangle_is_nondegenerate(p00, p10, p01, scene.geometry_epsilon) then
                HiddenLine3D.add_face({names[ui][vi], names[next_u][vi], names[ui][next_v]},
                    style, false, true)
                triangle_count = triangle_count + 1
            end
            if triangle_is_nondegenerate(p10, p11, p01, scene.geometry_epsilon) then
                HiddenLine3D.add_face({names[next_u][vi], names[next_u][next_v], names[ui][next_v]},
                    style, false, true)
                triangle_count = triangle_count + 1
            end
        end
    end

    if draw_mesh then
        for ui = 1, u_samples do
            local limit = v_periodic and v_samples or (v_samples - 1)
            local chain_edges = {}
            for vi = 1, limit do
                local next_v = vi % v_samples + 1
                chain_edges[#chain_edges + 1] = HiddenLine3D.add_edge(
                    names[ui][vi], names[ui][next_v],
                    mesh_visible_style, mesh_hidden_style)
            end
            add_chain(scene, chain_edges, v_periodic)
        end
        for vi = 1, v_samples do
            local limit = u_periodic and u_samples or (u_samples - 1)
            local chain_edges = {}
            for ui = 1, limit do
                local next_u = ui % u_samples + 1
                chain_edges[#chain_edges + 1] = HiddenLine3D.add_edge(
                    names[ui][vi], names[next_u][vi],
                    mesh_visible_style, mesh_hidden_style)
            end
            add_chain(scene, chain_edges, u_periodic)
        end
    end

    return triangle_count, names
end

function HiddenLine3D.add_parametric_curve(source, options)
    local scene = require_scene()
    options = options or {}
    local fn = compile_parametric(source, "u", "parametric curve")
    local minimum = tonumber(options.u_min) or 0
    local maximum = tonumber(options.u_max) or 1
    local samples = integer_option(options.samples, 64, 2, "curve samples")
    local closed = boolean_option(options.closed, false)
    local values = options.u_values or parameter_values(minimum, maximum, samples, closed)
    samples = #values
    local prefix = generated_prefix(scene, "curve")
    local names = {}

    if not (is_finite(minimum) and is_finite(maximum) and minimum ~= maximum) then
        fail("curve range must have two distinct finite endpoints")
    end

    for index, parameter in ipairs(values) do
        local point = evaluate_parametric(fn, "parametric curve", parameter)
        local name = ("%sp%d"):format(prefix, index)
        add_generated_vertex(scene, name, point)
        names[index] = name
    end

    local edge_count = closed and samples or (samples - 1)
    local chain_edges = {}
    for index = 1, edge_count do
        local following = index % samples + 1
        chain_edges[#chain_edges + 1] = HiddenLine3D.add_edge(
            names[index], names[following],
            options.visible_style, options.hidden_style)
    end
    add_chain(scene, chain_edges, closed)
    return edge_count
end

local function finite_surface_silhouette_option(options, key, fallback, label)
    local value = tonumber(options[key])
    if value == nil then value = fallback end
    if not is_finite(value) then
        fail(("%s must be a finite number"):format(label))
    end
    return value
end

local function periodic_parameter(value, minimum, maximum)
    local span = maximum - minimum
    return minimum + ((value - minimum) % span)
end

local function circular_parameter_distance(a, b, span)
    local difference = math.abs(a - b)
    return math.min(difference, span - difference)
end

-- Add the two apparent-contour branches of a regular parametric side surface.
-- The branches are not fixed parameter lines.  At every sampled v value Lua
-- solves
--
--     (S_u cross S_v) dot q = 0,
--
-- where q is the current parallel-projection ray.  Consequently their end
-- points are the projected tangency points of the v-boundary curves, and the
-- result follows changes to the view as well as changes to the surface.
function HiddenLine3D.add_parametric_surface_silhouette(source, options)
    local scene = require_scene()
    options = options or {}
    local fn = compile_parametric(source, "u,v", "parametric surface silhouette")
    local u_min = finite_surface_silhouette_option(
        options, "u_min", 0, "surface silhouette u minimum")
    local u_max = finite_surface_silhouette_option(
        options, "u_max", 2 * math.pi, "surface silhouette u maximum")
    local v_min = finite_surface_silhouette_option(
        options, "v_min", 0, "surface silhouette v minimum")
    local v_max = finite_surface_silhouette_option(
        options, "v_max", 1, "surface silhouette v maximum")
    local samples = integer_option(
        options.samples, 48, 2, "surface silhouette samples")
    local root_samples = integer_option(
        options.root_samples, 144, 16, "surface silhouette root samples")
    local u_periodic = boolean_option(options.u_periodic, true)
    local derivative_epsilon = finite_surface_silhouette_option(
        options, "derivative_epsilon", 1e-5,
        "surface silhouette derivative epsilon")
    local root_tolerance = finite_surface_silhouette_option(
        options, "root_tolerance", 1e-10,
        "surface silhouette root tolerance")

    if u_min == u_max or v_min == v_max then
        fail("surface silhouette parameter ranges must have distinct endpoints")
    end
    if derivative_epsilon <= 0 then
        fail("surface silhouette derivative epsilon must be positive")
    end
    if root_tolerance <= 0 then
        fail("surface silhouette root tolerance must be positive")
    end

    local u_span = u_max - u_min
    local v_span = v_max - v_min
    local absolute_u_span = math.abs(u_span)
    local absolute_v_span = math.abs(v_span)
    local u_step = absolute_u_span * derivative_epsilon
    local v_step = absolute_v_span * derivative_epsilon
    local ray = scene.projection_ray

    local function surface_point(u, v)
        if u_periodic then
            u = periodic_parameter(u, u_min, u_max)
        end
        return evaluate_parametric(fn, "parametric surface silhouette", u, v)
    end

    local function u_derivative(u, v)
        if u_periodic then
            return scale3(sub3(
                surface_point(u + u_step, v),
                surface_point(u - u_step, v)), 1 / (2 * u_step))
        end
        if u <= math.min(u_min, u_max) + u_step then
            return scale3(sub3(
                surface_point(u + u_step, v),
                surface_point(u, v)), 1 / u_step)
        end
        if u >= math.max(u_min, u_max) - u_step then
            return scale3(sub3(
                surface_point(u, v),
                surface_point(u - u_step, v)), 1 / u_step)
        end
        return scale3(sub3(
            surface_point(u + u_step, v),
            surface_point(u - u_step, v)), 1 / (2 * u_step))
    end

    local lower_v, upper_v = math.min(v_min, v_max), math.max(v_min, v_max)
    local function v_derivative(u, v)
        if v <= lower_v + v_step then
            return scale3(sub3(
                surface_point(u, v + v_step),
                surface_point(u, v)), 1 / v_step)
        end
        if v >= upper_v - v_step then
            return scale3(sub3(
                surface_point(u, v),
                surface_point(u, v - v_step)), 1 / v_step)
        end
        return scale3(sub3(
            surface_point(u, v + v_step),
            surface_point(u, v - v_step)), 1 / (2 * v_step))
    end

    local function silhouette_value(u, v)
        return dot3(cross3(u_derivative(u, v), v_derivative(u, v)), ray)
    end

    local function append_root(roots, root)
        if u_periodic then
            root = periodic_parameter(root, u_min, u_max)
        end
        local duplicate_tolerance = absolute_u_span * root_tolerance * 20
        for _, existing in ipairs(roots) do
            local distance = math.abs(existing - root)
            if u_periodic then
                distance = circular_parameter_distance(existing, root, absolute_u_span)
            end
            if distance <= duplicate_tolerance then return end
        end
        roots[#roots + 1] = root
    end

    local function bisect_root(left, right, left_value, right_value, v)
        if math.abs(left_value) <= root_tolerance then return left end
        if math.abs(right_value) <= root_tolerance then return right end

        for _ = 1, 56 do
            local middle = 0.5 * (left + right)
            local middle_value = silhouette_value(middle, v)
            if math.abs(middle_value) <= root_tolerance
                or math.abs(right - left) <= absolute_u_span * root_tolerance then
                return middle
            end
            if left_value * middle_value <= 0 then
                right, right_value = middle, middle_value
            else
                left, left_value = middle, middle_value
            end
        end
        return 0.5 * (left + right)
    end

    local function roots_at(v)
        local roots = {}
        local left = u_min
        local left_value = silhouette_value(left, v)

        for index = 1, root_samples do
            local right = u_min + u_span * index / root_samples
            local right_value = silhouette_value(right, v)

            if math.abs(left_value) <= root_tolerance then
                append_root(roots, left)
            end
            if left_value * right_value < 0 then
                append_root(roots,
                    bisect_root(left, right, left_value, right_value, v))
            elseif index == root_samples
                and math.abs(right_value) <= root_tolerance then
                append_root(roots, right)
            end

            left, left_value = right, right_value
        end

        table.sort(roots)
        return roots
    end

    local function outer_tangencies(v)
        local roots = roots_at(v)
        if #roots < 2 then
            fail(("surface silhouette found only %d tangency root(s) at v=%.17g; "
                .. "increase root samples or check that the surface has two apparent contours")
                :format(#roots, v))
        end

        local left, right
        for _, root in ipairs(roots) do
            local point = surface_point(root, v)
            local projected = project_point(scene, point)
            local tangency = {root = root, point = point, projected = projected}
            if left == nil
                or projected.x < left.projected.x
                or (math.abs(projected.x - left.projected.x) <= scene.geometry_epsilon
                    and projected.y < left.projected.y) then
                left = tangency
            end
            if right == nil
                or projected.x > right.projected.x
                or (math.abs(projected.x - right.projected.x) <= scene.geometry_epsilon
                    and projected.y > right.projected.y) then
                right = tangency
            end
        end

        if norm3(sub3(left.point, right.point)) <= scene.geometry_epsilon then
            fail(("surface silhouette tangency roots collapse at v=%.17g"):format(v))
        end
        return left, right
    end

    local left_points, right_points = {}, {}
    local v_values = parameter_values(v_min, v_max, samples, false)

    for _, v in ipairs(v_values) do
        local left, right = outer_tangencies(v)
        left_points[#left_points + 1] = left.point
        right_points[#right_points + 1] = right.point
    end

    local visible_style = trim(options.visible_style)
    if visible_style == "" then visible_style = scene.visible_style end
    local hidden_style = trim(options.hidden_style)
    -- An apparent contour is itself a visible boundary.  Giving hidden
    -- fragments the same style also prevents tiny numerical face-overlap
    -- decisions from introducing dashed pinholes along the silhouette.
    if hidden_style == "" then hidden_style = visible_style end

    local function add_branch(points, side)
        local prefix = generated_prefix(scene, "surface-silhouette-" .. side)
        local names = {}
        for index, point in ipairs(points) do
            local name = ("%sp%d"):format(prefix, index)
            add_generated_vertex(scene, name, point)
            names[index] = name
        end

        local chain_edges = {}
        for index = 1, #names - 1 do
            chain_edges[#chain_edges + 1] = HiddenLine3D.add_edge(
                names[index], names[index + 1], visible_style, hidden_style)
        end
        add_chain(scene, chain_edges, false)
    end

    add_branch(left_points, "left")
    add_branch(right_points, "right")

    local section_v = tonumber(options.section_v)
    if section_v ~= nil then
        if not is_finite(section_v) or section_v < lower_v - scene.geometry_epsilon
            or section_v > upper_v + scene.geometry_epsilon then
            fail("surface silhouette section v must lie inside the surface v range")
        end
        if not u_periodic or u_span <= 0 then
            fail("surface silhouette section curve requires an increasing periodic u range")
        end

        local section_samples = integer_option(
            options.section_samples, 96, 8, "surface silhouette section samples")
        local section_visible_style = trim(options.section_visible_style)
        if section_visible_style == "" then
            section_visible_style = scene.visible_style
        end
        local section_hidden_style = trim(options.section_hidden_style)
        if section_hidden_style == "" then
            section_hidden_style = scene.hidden_style
        end

        local left, right = outer_tangencies(section_v)
        local first_root = math.min(left.root, right.root)
        local second_root = math.max(left.root, right.root)
        local camera_orientation = dot3(ray, scene.depth_vector)
        if math.abs(camera_orientation) <= scene.geometry_epsilon then
            fail("surface silhouette projection ray is incompatible with the depth vector")
        end

        local function style_for_arc(start_parameter, stop_parameter)
            local middle = 0.5 * (start_parameter + stop_parameter)
            if silhouette_value(middle, section_v) * camera_orientation > 0 then
                return section_visible_style
            end
            return section_hidden_style
        end

        local function add_section_arc(start_parameter, stop_parameter, suffix)
            local fraction = (stop_parameter - start_parameter) / u_span
            local arc_segments = math.max(
                2, math.floor(section_samples * fraction + 0.5))
            local style = style_for_arc(start_parameter, stop_parameter)
            local prefix = generated_prefix(scene, "surface-section-" .. suffix)
            local names = {}

            for index = 0, arc_segments do
                local parameter = start_parameter
                    + (stop_parameter - start_parameter) * index / arc_segments
                local point = surface_point(parameter, section_v)
                local name = ("%sp%d"):format(prefix, index + 1)
                add_generated_vertex(scene, name, point)
                names[#names + 1] = name
            end

            local chain_edges = {}
            for index = 1, #names - 1 do
                -- Both styles are deliberately identical: front/back is
                -- determined analytically from the surface normal, so the
                -- triangulated occluder cannot create a short false-color
                -- fragment next to a tangency point.
                chain_edges[#chain_edges + 1] = HiddenLine3D.add_edge(
                    names[index], names[index + 1], style, style)
            end
            add_chain(scene, chain_edges, false)
        end

        add_section_arc(first_root, second_root, "first")
        add_section_arc(second_root, first_root + u_span, "second")
    end

    return {
        left_points = left_points,
        right_points = right_points,
        section_v = section_v,
    }
end

local function finite_revolved_option(options, key, fallback, label)
    local value = tonumber(options[key])
    if value == nil then value = fallback end
    if not is_finite(value) then
        fail(("%s must be a finite number"):format(label))
    end
    return value
end

local function ensure_vertex_at(scene, name, point, internal)
    name = trim(name)
    if name == "" then fail("generated vertex name must not be empty") end

    local existing = scene.vertices[name]
    if existing ~= nil then
        local difference = {
            existing.point[1] - point[1],
            existing.point[2] - point[2],
            existing.point[3] - point[3],
        }
        if norm3(difference) > scene.geometry_epsilon * 10 then
            fail("vertex '" .. name .. "' already exists at different coordinates")
        end
        return existing
    end

    return HiddenLine3D.add_vertex(name,
        ("%.17g,%.17g,%.17g"):format(point[1], point[2], point[3]), internal)
end

function HiddenLine3D.add_revolved_vertex(name, options)
    local scene = require_scene()
    options = options or {}
    local center_x = finite_revolved_option(options, "center_x", 0, "revolved vertex center x")
    local center_y = finite_revolved_option(options, "center_y", 0, "revolved vertex center y")
    local z = finite_revolved_option(options, "z", 0, "revolved vertex z")
    local radius = finite_revolved_option(options, "radius", 1, "revolved vertex radius")
    local angle = finite_revolved_option(options, "angle", 0, "revolved vertex angle")

    if radius < -scene.geometry_epsilon then
        fail("revolved vertex radius must be non-negative")
    end
    radius = math.max(0, radius)
    return ensure_vertex_at(scene, name, {
        center_x + radius * math.cos(angle),
        center_y + radius * math.sin(angle),
        z,
    }, false)
end

-- A circular section is represented by chords. Include the analytic
-- tangencies in the angle grid so the silhouette intersects its rim exactly.
local function revolved_angles(scene, slope, samples)
    local full_turn = 2 * math.pi
    local grid = parameter_values(0, full_turn, samples, true)
    local ray = scene.projection_ray
    local horizontal = math.sqrt(ray[1]^2 + ray[2]^2)
    if horizontal <= scene.geometry_epsilon then return grid end
    -- For r=r(z), the lateral normal is (cos(u),sin(u),-r').
    local ratio = slope * ray[3] / horizontal
    if math.abs(ratio) > 1 + scene.geometry_epsilon then return grid end
    local phase = math.atan(ray[2], ray[1])
    local offset = math.acos(math.max(-1, math.min(1, ratio)))
    local tangents = {(phase - offset) % full_turn, (phase + offset) % full_turn}
    for _, tangent in ipairs(tangents) do
        local nearest, gap = 1, full_turn
        for index, existing in ipairs(grid) do
            local distance = circular_parameter_distance(existing, tangent, full_turn)
            if distance < gap then nearest, gap = index, distance end
        end
        if gap <= math.max(scene.parameter_epsilon, scene.geometry_epsilon) then
            grid[nearest] = tangent
        else
            grid[#grid + 1] = tangent
        end
    end
    table.sort(grid)
    return grid, tangents
end

function HiddenLine3D.add_revolved_solid(options)
    local scene = require_scene()
    options = options or {}
    local center_x = finite_revolved_option(options, "center_x", 0, "revolved solid center x")
    local center_y = finite_revolved_option(options, "center_y", 0, "revolved solid center y")
    local z_bottom = finite_revolved_option(options, "z_bottom", 0, "revolved solid bottom z")
    local z_top = finite_revolved_option(options, "z_top", 1, "revolved solid top z")
    local radius_bottom = finite_revolved_option(
        options, "radius_bottom", 1, "revolved solid bottom radius")
    local radius_top = finite_revolved_option(
        options, "radius_top", 1, "revolved solid top radius")
    local samples = integer_option(options.samples, 96, 8, "revolved solid samples")

    if math.abs(z_top - z_bottom) <= scene.geometry_epsilon then
        fail("revolved solid top z and bottom z must be different")
    end
    if radius_bottom < -scene.geometry_epsilon or radius_top < -scene.geometry_epsilon then
        fail("revolved solid radii must be non-negative")
    end
    radius_bottom = math.max(0, radius_bottom)
    radius_top = math.max(0, radius_top)
    if radius_bottom <= scene.geometry_epsilon and radius_top <= scene.geometry_epsilon then
        fail("revolved solid must have a positive radius at one end")
    end

    local draw_bottom_rim = boolean_option(options.draw_bottom_rim, true)
    local draw_top_rim = boolean_option(options.draw_top_rim, true)
    local draw_silhouette = boolean_option(options.draw_silhouette, true)
    local surface_style = trim(options.surface_style)
    local bottom_visible_style = trim(options.bottom_visible_style)
    local bottom_hidden_style = trim(options.bottom_hidden_style)
    local top_visible_style = trim(options.top_visible_style)
    local top_hidden_style = trim(options.top_hidden_style)
    local silhouette_visible_style = trim(options.silhouette_visible_style)
    local silhouette_hidden_style = trim(options.silhouette_hidden_style)
    local slope = (radius_top - radius_bottom) / (z_top - z_bottom)
    local angles, candidate_angles = revolved_angles(scene, slope, samples)

    -- The side surface and both rims use the same angular samples.  Their
    -- polygonal boundaries therefore coincide exactly, avoiding z-fighting
    -- fragments while keeping the hidden/visible decision automatic.
    local radius_intercept = radius_bottom - slope * z_bottom
    local surface_source = ("return {%.17g+(%.17g+%.17g*v)*cos(u),"
        .. "%.17g+(%.17g+%.17g*v)*sin(u),v}")
        :format(center_x, radius_intercept, slope,
            center_y, radius_intercept, slope)
    local first_face = #scene.faces + 1
    local _, side_vertices = HiddenLine3D.add_parametric_surface(surface_source, {
        u_min = 0,
        u_max = 2 * math.pi,
        u_samples = samples,
        u_values = angles,
        u_periodic = true,
        v_min = z_bottom,
        v_max = z_top,
        v_samples = 2,
        v_periodic = false,
        style = surface_style,
        draw_mesh = false,
    })

    -- The end disks also occlude other geometry. A radial fan reuses the
    -- side's sampled boundary exactly, without drawing any fan edges.
    local function add_cap(radius, z, column)
        if radius <= scene.geometry_epsilon then return end
        local center = generated_prefix(scene, "cap") .. "center"
        local center_point = {center_x, center_y, z}
        add_generated_vertex(scene, center, center_point)
        for index, row in ipairs(side_vertices) do
            local a, b = row[column], side_vertices[index % #side_vertices + 1][column]
            if triangle_is_nondegenerate(center_point, scene.vertices[a].point,
                    scene.vertices[b].point, scene.geometry_epsilon) then
                HiddenLine3D.add_face({center, a, b}, surface_style, false, true)
            end
        end
    end
    add_cap(radius_bottom, z_bottom, 1)
    add_cap(radius_top, z_top, 2)

    local function add_rim(radius, z, visible_style, hidden_style)
        local source = ("return {%.17g+%.17g*cos(u),%.17g+%.17g*sin(u),%.17g}")
            :format(center_x, radius, center_y, radius, z)
        HiddenLine3D.add_parametric_curve(source, {
            u_min = 0,
            u_max = 2 * math.pi,
            samples = samples,
            closed = true,
            u_values = angles,
            visible_style = visible_style,
            hidden_style = hidden_style,
        })
    end

    if draw_bottom_rim and radius_bottom > scene.geometry_epsilon then
        add_rim(radius_bottom, z_bottom, bottom_visible_style, bottom_hidden_style)
    end
    if draw_top_rim and radius_top > scene.geometry_epsilon then
        add_rim(radius_top, z_top, top_visible_style, top_hidden_style)
    end

    if not draw_silhouette or not candidate_angles then
        return {left_angle = nil, right_angle = nil}
    end

    local reference_radius, reference_z = radius_bottom, z_bottom
    if reference_radius <= scene.geometry_epsilon then
        reference_radius, reference_z = radius_top, z_top
    end
    local reference_points = {}
    for index, angle in ipairs(candidate_angles) do
        local point = {
            center_x + reference_radius * math.cos(angle),
            center_y + reference_radius * math.sin(angle),
            reference_z,
        }
        reference_points[index] = project_point(scene, point)
    end
    local left_index, right_index = 1, 2
    local x_difference = reference_points[1].x - reference_points[2].x
    if x_difference > scene.geometry_epsilon
        or (math.abs(x_difference) <= scene.geometry_epsilon
            and reference_points[1].y > reference_points[2].y) then
        left_index, right_index = 2, 1
    end
    local left_angle = candidate_angles[left_index]
    local right_angle = candidate_angles[right_index]

    local raw_prefix = trim(options.name_prefix)
    local prefix_is_generated = raw_prefix == ""
    local name_prefix = raw_prefix
    if prefix_is_generated then
        name_prefix = generated_prefix(scene, "revolved")
    elseif name_prefix:sub(-1) ~= "-" then
        name_prefix = name_prefix .. "-"
    end

    local function resolve_name(value, suffix)
        value = trim(value)
        if value ~= "" then return value, false end
        return name_prefix .. suffix, true
    end

    local left_bottom_name, left_bottom_internal = resolve_name(
        options.left_bottom_name, "left-bottom")
    local right_bottom_name, right_bottom_internal = resolve_name(
        options.right_bottom_name, "right-bottom")
    local left_top_name, left_top_internal = resolve_name(options.left_top_name, "left-top")
    local right_top_name, right_top_internal = resolve_name(options.right_top_name, "right-top")

    local function merge_apex_names(radius, left_name, left_internal, right_name, right_internal,
        suffix)
        if radius > scene.geometry_epsilon then
            return left_name, left_internal, right_name, right_internal
        end
        local explicit_left = not left_internal
        local explicit_right = not right_internal
        if explicit_left and explicit_right and left_name ~= right_name then
            fail("coincident apex names must match ('" .. left_name .. "' versus '" .. right_name .. "')")
        end
        local apex_name
        local apex_internal
        if explicit_left then
            apex_name, apex_internal = left_name, false
        elseif explicit_right then
            apex_name, apex_internal = right_name, false
        else
            apex_name, apex_internal = name_prefix .. suffix, true
        end
        return apex_name, apex_internal, apex_name, apex_internal
    end

    left_bottom_name, left_bottom_internal, right_bottom_name, right_bottom_internal =
        merge_apex_names(radius_bottom,
            left_bottom_name, left_bottom_internal, right_bottom_name, right_bottom_internal,
            "bottom-apex")
    left_top_name, left_top_internal, right_top_name, right_top_internal =
        merge_apex_names(radius_top,
            left_top_name, left_top_internal, right_top_name, right_top_internal,
            "top-apex")

    local function point_on_end(radius, z, angle)
        return {
            center_x + radius * math.cos(angle),
            center_y + radius * math.sin(angle),
            z,
        }
    end

    ensure_vertex_at(scene, left_bottom_name,
        point_on_end(radius_bottom, z_bottom, left_angle), left_bottom_internal)
    ensure_vertex_at(scene, right_bottom_name,
        point_on_end(radius_bottom, z_bottom, right_angle), right_bottom_internal)
    ensure_vertex_at(scene, left_top_name,
        point_on_end(radius_top, z_top, left_angle), left_top_internal)
    ensure_vertex_at(scene, right_top_name,
        point_on_end(radius_top, z_top, right_angle), right_top_internal)

    -- A convex solid cannot hide its own apparent contour. Tiny triangles
    -- near the apex otherwise create spurious hidden fragments. Other
    -- objects must still be able to occlude either generator.
    local solid = {}
    for index = first_face, #scene.faces do scene.faces[index].convex_solid = solid end
    local function add_contour(a, b)
        if a == b then return end
        local edge = HiddenLine3D.add_edge(a, b, silhouette_visible_style, silhouette_hidden_style)
        edge.contour_of = edge.contour_of or {}
        edge.contour_of[solid] = true
    end
    add_contour(left_bottom_name, left_top_name)
    add_contour(right_bottom_name, right_top_name)

    return {
        left_angle = left_angle,
        right_angle = right_angle,
        left_bottom_name = left_bottom_name,
        right_bottom_name = right_bottom_name,
        left_top_name = left_top_name,
        right_top_name = right_top_name,
    }
end

local function project_vertex(scene, vertex)
    local projected = vertex.point:multiply(scene.transform)
    vertex.projected = {
        x = projected[1],
        y = projected[2],
        depth = projected[3],
    }
    return vertex.projected
end

local function face_points3(scene, face)
    local points = {}
    for _, name in ipairs(face.names) do
        local vertex = scene.vertices[name]
        if vertex == nil then
            fail("face refers to undefined vertex '" .. name .. "'")
        end
        points[#points + 1] = {vertex.point[1], vertex.point[2], vertex.point[3]}
    end
    return points
end

local function newell_normal(points)
    local normal = {0, 0, 0}
    for index, point in ipairs(points) do
        local next_point = points[index % #points + 1]
        normal[1] = normal[1] + (point[2] - next_point[2]) * (point[3] + next_point[3])
        normal[2] = normal[2] + (point[3] - next_point[3]) * (point[1] + next_point[1])
        normal[3] = normal[3] + (point[1] - next_point[1]) * (point[2] + next_point[2])
    end
    return normal
end

local function cross2(a, b, c)
    return (b[1] - a[1]) * (c[2] - a[2])
        - (b[2] - a[2]) * (c[1] - a[1])
end

local function polygon_area2(points)
    local area = 0
    for index, point in ipairs(points) do
        local next_point = points[index % #points + 1]
        area = area + point[1] * next_point[2] - next_point[1] * point[2]
    end
    return area / 2
end

local function point_in_triangle2(point, a, b, c, orientation, epsilon)
    return orientation * cross2(a, b, point) >= -epsilon
        and orientation * cross2(b, c, point) >= -epsilon
        and orientation * cross2(c, a, point) >= -epsilon
end

local function triangulate_face(scene, face)
    local points3 = face_points3(scene, face)
    local normal = newell_normal(points3)
    local normal_length = norm3(normal)

    if normal_length <= scene.geometry_epsilon then
        fail("face is degenerate: " .. table.concat(face.names, ","))
    end

    local origin = points3[1]
    for index = 2, #points3 do
        local distance = math.abs(dot3(sub3(points3[index], origin), normal)) / normal_length
        if distance > scene.geometry_epsilon then
            fail("face is not planar: " .. table.concat(face.names, ","))
        end
    end
    -- Retain the supporting plane so a curve or section edge lying on this
    -- very face is not later classified as hidden by the face itself.
    face.plane_origin = origin
    face.plane_normal = normal
    face.plane_normal_length = normal_length

    local abs_normal = {math.abs(normal[1]), math.abs(normal[2]), math.abs(normal[3])}
    local drop_axis = 1
    if abs_normal[2] > abs_normal[drop_axis] then drop_axis = 2 end
    if abs_normal[3] > abs_normal[drop_axis] then drop_axis = 3 end

    local points2 = {}
    for _, point in ipairs(points3) do
        if drop_axis == 1 then
            points2[#points2 + 1] = {point[2], point[3]}
        elseif drop_axis == 2 then
            points2[#points2 + 1] = {point[1], point[3]}
        else
            points2[#points2 + 1] = {point[1], point[2]}
        end
    end

    local signed_area = polygon_area2(points2)
    if math.abs(signed_area) <= scene.geometry_epsilon then
        fail("face has zero projected area in its own plane: " .. table.concat(face.names, ","))
    end
    local orientation = signed_area > 0 and 1 or -1

    local indices = {}
    for index = 1, #points2 do indices[index] = index end
    local triangles = {}
    local guard = 0

    while #indices > 3 do
        guard = guard + 1
        if guard > #points2 * #points2 then
            fail("could not triangulate face; check vertex order: " .. table.concat(face.names, ","))
        end

        local ear_found = false
        for position = 1, #indices do
            local previous = indices[(position - 2) % #indices + 1]
            local current = indices[position]
            local following = indices[position % #indices + 1]
            local a, b, c = points2[previous], points2[current], points2[following]

            if orientation * cross2(a, b, c) > scene.geometry_epsilon then
                local contains_other = false
                for _, candidate in ipairs(indices) do
                    if candidate ~= previous and candidate ~= current and candidate ~= following
                        and point_in_triangle2(points2[candidate], a, b, c, orientation,
                            scene.geometry_epsilon) then
                        contains_other = true
                        break
                    end
                end

                if not contains_other then
                    triangles[#triangles + 1] = {previous, current, following}
                    table.remove(indices, position)
                    ear_found = true
                    break
                end
            end
        end

        if not ear_found then
            fail("could not find an ear while triangulating face: " .. table.concat(face.names, ","))
        end
    end

    triangles[#triangles + 1] = {indices[1], indices[2], indices[3]}
    return triangles
end

local function prepare_geometry(scene)
    for _, vertex in ipairs(scene.vertex_order) do
        project_vertex(scene, vertex)
    end

    scene.triangles = {}
    for _, face in ipairs(scene.faces) do
        local triangle_indices = triangulate_face(scene, face)
        face.triangles = {}

        for _, indices in ipairs(triangle_indices) do
            local triangle = {
                scene.vertices[face.names[indices[1]]].projected,
                scene.vertices[face.names[indices[2]]].projected,
                scene.vertices[face.names[indices[3]]].projected,
                face = face,
            }
            face.triangles[#face.triangles + 1] = triangle
            if face.occludes then
                scene.triangles[#scene.triangles + 1] = triangle
            end
        end
    end

    for _, edge in ipairs(scene.edges) do
        edge.va = scene.vertices[edge.a]
        edge.vb = scene.vertices[edge.b]
        if edge.va == nil then fail("edge refers to undefined vertex '" .. edge.a .. "'") end
        if edge.vb == nil then fail("edge refers to undefined vertex '" .. edge.b .. "'") end
    end
end

local function clip_segment_to_triangle(p0, p1, triangle, epsilon)
    local a, b, c = triangle[1], triangle[2], triangle[3]
    local area = cross2({a.x, a.y}, {b.x, b.y}, {c.x, c.y})
    if math.abs(area) <= epsilon then
        return nil
    end
    local orientation = area > 0 and 1 or -1
    local low, high = 0, 1
    local triangle_points = {a, b, c}

    for index = 1, 3 do
        local q = triangle_points[index]
        local r = triangle_points[index % 3 + 1]
        local edge_x, edge_y = r.x - q.x, r.y - q.y
        local value0 = orientation * (edge_x * (p0.y - q.y) - edge_y * (p0.x - q.x))
        local value1 = orientation * (edge_x * (p1.y - q.y) - edge_y * (p1.x - q.x))
        local delta = value1 - value0

        if math.abs(delta) <= epsilon then
            if value0 < -epsilon then return nil end
        else
            -- Tolerance decides parallelism. Expanding the half-plane here
            -- would turn a single tangential contact into a spurious interval.
            local boundary = -value0 / delta
            if delta > 0 then
                if boundary > low then low = boundary end
            else
                if boundary < high then high = boundary end
            end
            if low > high + epsilon then return nil end
        end
    end

    low = math.max(0, low)
    high = math.min(1, high)
    if high - low <= epsilon then return nil end
    return low, high
end

local function interpolate_projected(a, b, parameter)
    return {
        x = a.x + (b.x - a.x) * parameter,
        y = a.y + (b.y - a.y) * parameter,
        depth = a.depth + (b.depth - a.depth) * parameter,
    }
end

local function triangle_depth_at(triangle, point, epsilon)
    local a, b, c = triangle[1], triangle[2], triangle[3]
    local denominator = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
    if math.abs(denominator) <= epsilon then return nil end

    local beta = ((point.x - a.x) * (c.y - a.y)
        - (point.y - a.y) * (c.x - a.x)) / denominator
    local gamma = ((b.x - a.x) * (point.y - a.y)
        - (b.y - a.y) * (point.x - a.x)) / denominator
    local alpha = 1 - beta - gamma
    return alpha * a.depth + beta * b.depth + gamma * c.depth
end

local function hidden_interval_from_triangle(scene, edge, triangle)
    local face = triangle.face
    if face.convex_solid and edge.contour_of and edge.contour_of[face.convex_solid] then
        return nil
    end
    if face.vertex_set[edge.a] and face.vertex_set[edge.b] then
        return nil
    end

    -- A section boundary often introduces new vertices inside an existing
    -- side face.  Its endpoints therefore are not members of face.vertex_set,
    -- even though the whole edge lies on the face.  Without this coplanarity
    -- check, roundoff in projected triangle depths can turn a short end of a
    -- genuinely visible boundary into a dashed self-occluded fragment.
    local plane_tolerance = math.max(
        scene.geometry_epsilon * 20, scene.depth_epsilon * 2)
    local function distance_to_face_plane(vertex)
        return math.abs(dot3(
            sub3(vertex.point, face.plane_origin),
            face.plane_normal)) / face.plane_normal_length
    end
    if distance_to_face_plane(edge.va) <= plane_tolerance
        and distance_to_face_plane(edge.vb) <= plane_tolerance then
        return nil
    end

    local p0, p1 = edge.va.projected, edge.vb.projected
    local low, high = clip_segment_to_triangle(p0, p1, triangle, scene.geometry_epsilon)
    if low == nil then return nil end

    local low_point = interpolate_projected(p0, p1, low)
    local high_point = interpolate_projected(p0, p1, high)
    local face_low = triangle_depth_at(triangle, low_point, scene.geometry_epsilon)
    local face_high = triangle_depth_at(triangle, high_point, scene.geometry_epsilon)
    if face_low == nil or face_high == nil then return nil end

    local difference_low = face_low - low_point.depth
    local difference_high = face_high - high_point.depth
    local epsilon = scene.depth_epsilon

    if difference_low <= epsilon and difference_high <= epsilon then
        return nil
    end
    if difference_low >= -epsilon and difference_high >= -epsilon then
        return {low, high}
    end

    local denominator = difference_high - difference_low
    if math.abs(denominator) <= scene.geometry_epsilon then
        return nil
    end
    -- Split at equal depths, not at a displaced tolerance plane.
    local crossing = low + (high - low) * (-difference_low) / denominator
    crossing = math.max(low, math.min(high, crossing))

    if difference_low > epsilon then
        if crossing - low > scene.parameter_epsilon then return {low, crossing} end
    else
        if high - crossing > scene.parameter_epsilon then return {crossing, high} end
    end
    return nil
end

local function merge_intervals(intervals, epsilon)
    table.sort(intervals, function(a, b)
        if math.abs(a[1] - b[1]) <= epsilon then return a[2] < b[2] end
        return a[1] < b[1]
    end)

    local merged = {}
    for _, interval in ipairs(intervals) do
        local low = math.max(0, interval[1])
        local high = math.min(1, interval[2])
        if high - low > epsilon then
            local previous = merged[#merged]
            if previous and low <= previous[2] + epsilon then
                previous[2] = math.max(previous[2], high)
            else
                merged[#merged + 1] = {low, high}
            end
        end
    end
    return merged
end

-- PGF reads each dimensionless xy multiplier at TeX's 16-bit fixed-point
-- precision. An end-on edge still exports its named coordinates for labels
-- and marks, but should not send identical endpoints to the PDF stroker.
local function tikz_scalar(value)
    local magnitude = math.floor(math.abs(value) * 65536 + 0.5)
    return value < 0 and -magnitude or magnitude
end

local function edge_segments(scene, edge)
    local hidden = {}
    for _, triangle in ipairs(scene.triangles) do
        local interval = hidden_interval_from_triangle(scene, edge, triangle)
        if interval then hidden[#hidden + 1] = interval end
    end
    hidden = merge_intervals(hidden, scene.parameter_epsilon)

    local result = {}
    local function append(low, high, occluded)
        local a = interpolate_projected(edge.va.projected, edge.vb.projected, low)
        local b = interpolate_projected(edge.va.projected, edge.vb.projected, high)
        if tikz_scalar(a.x) ~= tikz_scalar(b.x) or tikz_scalar(a.y) ~= tikz_scalar(b.y) then
            result[#result + 1] = {low, high, occluded}
        end
    end
    local cursor = 0
    for _, interval in ipairs(hidden) do
        if interval[1] - cursor > scene.parameter_epsilon then
            append(cursor, interval[1], false)
        end
        append(interval[1], interval[2], true)
        cursor = math.max(cursor, interval[2])
    end
    if 1 - cursor > scene.parameter_epsilon then
        append(cursor, 1, false)
    end
    return result
end

local function tikz_name(value)
    local safe = tostring(value):gsub("[^%w:._-]", "-")
    if safe == "" then safe = "point" end
    return safe
end

local function emit(text)
    tex.sprint(text)
end

local function emit_coordinates(scene)
    for _, vertex in ipairs(scene.vertex_order) do
        if not vertex.internal then
            emit(("\\coordinate (%s%s) at (%.10f,%.10f);")
                :format(tikz_name(scene.coordinate_prefix), tikz_name(vertex.name),
                    vertex.projected.x, vertex.projected.y))
        end
    end
end

local function emit_faces(scene)
    local faces = {}
    for _, face in ipairs(scene.faces) do
        local style = face.style ~= "" and face.style or scene.face_style
        if style ~= "" then
            local average_depth = 0
            for _, name in ipairs(face.names) do
                average_depth = average_depth + scene.vertices[name].projected.depth
            end
            average_depth = average_depth / #face.names
            faces[#faces + 1] = {face = face, style = style, depth = average_depth}
        end
    end

    table.sort(faces, function(a, b) return a.depth < b.depth end)
    for _, entry in ipairs(faces) do
        local parts = {}
        for _, name in ipairs(entry.face.names) do
            local point = scene.vertices[name].projected
            parts[#parts + 1] = ("(%.10f,%.10f)"):format(point.x, point.y)
        end
        emit(("\\path[%s] %s -- cycle;"):format(entry.style, table.concat(parts, " -- ")))
    end
end

local function emit_edge_piece(scene, edge, segment, hidden)
    local a, b = edge.va.projected, edge.vb.projected
    local start_point = interpolate_projected(a, b, segment[1])
    local stop_point = interpolate_projected(a, b, segment[2])
    local style

    if hidden then
        style = edge.hidden_style ~= "" and edge.hidden_style or scene.hidden_style
    else
        style = edge.visible_style ~= "" and edge.visible_style or scene.visible_style
    end

    emit(("\\draw[%s] (%.10f,%.10f) -- (%.10f,%.10f);")
        :format(style, start_point.x, start_point.y, stop_point.x, stop_point.y))
end

local function edge_piece_data(scene, edge, segment)
    local a, b = edge.va.projected, edge.vb.projected
    local hidden = segment[3]
    local style
    if hidden then
        style = edge.hidden_style ~= "" and edge.hidden_style or scene.hidden_style
    else
        style = edge.visible_style ~= "" and edge.visible_style or scene.visible_style
    end
    return {
        hidden = hidden,
        style = style,
        start_point = interpolate_projected(a, b, segment[1]),
        stop_point = interpolate_projected(a, b, segment[2]),
    }
end

local function screen_points_close(a, b, epsilon)
    local dx, dy = a.x - b.x, a.y - b.y
    return dx * dx + dy * dy <= epsilon * epsilon
end

local function build_chain_runs(scene, chain, pieces_by_edge)
    local runs = {}
    local current = nil

    local function flush()
        if current ~= nil and #current.points >= 2 then
            runs[#runs + 1] = current
        end
        current = nil
    end

    for _, edge in ipairs(chain.edges) do
        for _, segment in ipairs(pieces_by_edge[edge]) do
            local piece = edge_piece_data(scene, edge, segment)
            local dx = piece.stop_point.x - piece.start_point.x
            local dy = piece.stop_point.y - piece.start_point.y
            if dx * dx + dy * dy > scene.geometry_epsilon * scene.geometry_epsilon then
                local can_extend = current ~= nil
                    and current.hidden == piece.hidden
                    and current.style == piece.style
                    and screen_points_close(current.points[#current.points], piece.start_point,
                        scene.geometry_epsilon * 10)

                if can_extend then
                    current.points[#current.points + 1] = piece.stop_point
                else
                    flush()
                    current = {
                        hidden = piece.hidden,
                        style = piece.style,
                        points = {piece.start_point, piece.stop_point},
                    }
                end
            end
        end
    end
    flush()
    return runs
end

local function emit_chain_run(run)
    local points = {}
    for _, point in ipairs(run.points) do
        points[#points + 1] = ("(%.10f,%.10f)"):format(point.x, point.y)
    end
    emit(("\\draw[%s] %s;"):format(run.style, table.concat(points, " -- ")))
end

function HiddenLine3D.render()
    local scene = require_scene()
    prepare_geometry(scene)
    emit_coordinates(scene)
    emit_faces(scene)

    local pieces_by_edge = {}
    local runs_by_chain = {}
    local hidden_count = 0
    for _, edge in ipairs(scene.edges) do
        local pieces = edge_segments(scene, edge)
        pieces_by_edge[edge] = pieces
        for _, segment in ipairs(pieces) do
            if segment[3] then hidden_count = hidden_count + 1 end
        end
    end

    for _, chain in ipairs(scene.chains) do
        runs_by_chain[chain] = build_chain_runs(scene, chain, pieces_by_edge)
    end

    -- Hidden pieces first, then visible pieces, for clean joins at split points.
    for _, hidden in ipairs({true, false}) do
        for _, edge in ipairs(scene.edges) do
            if not edge.in_chain then
                for _, segment in ipairs(pieces_by_edge[edge]) do
                    if segment[3] == hidden then
                        emit_edge_piece(scene, edge, segment, hidden)
                    end
                end
            end
        end
        for _, chain in ipairs(scene.chains) do
            for _, run in ipairs(runs_by_chain[chain]) do
                if run.hidden == hidden then emit_chain_run(run) end
            end
        end
    end

    texio.write_nl("term and log",
        ("tikz3d-hidden-lines: %d vertices, %d faces, %d edges, %d hidden pieces")
            :format(#scene.vertex_order, #scene.faces, #scene.edges, hidden_count))

    current_scene = nil
end

return HiddenLine3D
