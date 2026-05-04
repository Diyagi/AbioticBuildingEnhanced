
local M = {}

function M.Normalize(v)
    local len = math.sqrt(v.X*v.X + v.Y*v.Y + v.Z*v.Z)
    if len < 0.0001 then return {X=0, Y=0, Z=1} end
    return {X=v.X/len, Y=v.Y/len, Z=v.Z/len}
end

function M.RotateAroundNormal(T, N, angle)
    local cos = math.cos(angle)
    local sin = math.sin(angle)
    return {
        X = T.X*cos + (N.Y*T.Z - N.Z*T.Y)*sin,
        Y = T.Y*cos + (N.Z*T.X - N.X*T.Z)*sin,
        Z = T.Z*cos + (N.X*T.Y - N.Y*T.X)*sin,
    }
end

function M.BuildTBN(normal, angle)
    local N = M.Normalize(normal)

    local worldFwd = {X=1, Y=0, Z=0}
    local dot = worldFwd.X*N.X + worldFwd.Y*N.Y + worldFwd.Z*N.Z
    local T = M.Normalize({
        X = worldFwd.X - dot*N.X,
        Y = worldFwd.Y - dot*N.Y,
        Z = worldFwd.Z - dot*N.Z,
    })

    if math.abs(dot) > 0.99 then
        local worldRight = {X=0, Y=1, Z=0}
        dot = worldRight.X*N.X + worldRight.Y*N.Y + worldRight.Z*N.Z
        T = M.Normalize({
            X = worldRight.X - dot*N.X,
            Y = worldRight.Y - dot*N.Y,
            Z = worldRight.Z - dot*N.Z,
        })
    end

    T = M.RotateAroundNormal(T, N, math.rad(angle))

    local B = {
        X = N.Y*T.Z - N.Z*T.Y,
        Y = N.Z*T.X - N.X*T.Z,
        Z = N.X*T.Y - N.Y*T.X,
    }
    return T, B, N
end

function M.GetStaticMeshExtents(staticMesh)
    local box = staticMesh:GetBoundingBox()
    return {
        X = (box.max.X - box.min.X) / 2,
        Y = (box.max.Y - box.min.Y) / 2,
        Z = (box.max.Z - box.min.Z) / 2,
    }
end

function M.CalcNudge(loc, T, B, gridSizeT, gridSizeB)
    local u = loc.X*T.X + loc.Y*T.Y + loc.Z*T.Z
    local v = loc.X*B.X + loc.Y*B.Y + loc.Z*B.Z

    local snapU = math.floor(u / gridSizeT + 0.5) * gridSizeT
    local snapV = math.floor(v / gridSizeB + 0.5) * gridSizeB

    return u - snapU, v - snapV
end

return M
