import Foundation
import simd

// Node-and-beam solver for the G16 car. Mirrors the beam model used by the plane game
// (spring k, damping c, yield strain "give", break strain "snap"), with a simple floor.

struct CarData: Decodable {
    let nodes: [[Double]]     // [x, y, z, mass]  (y is up)
    let beams: [[Double]]     // [a, b, k, c, give, snap]
    let substeps: Int
}

/// Oriented box used for prop collision: centre, three unit axes, half-sizes along each axis.
struct OBB {
    let center: SIMD3<Float>
    let axes: [SIMD3<Float>]
    let half: SIMD3<Float>
}

final class CarSolver {
    /// Static boxes the car's nodes cannot pass through.
    var obstacles: [OBB] = []
    private(set) var pos: [SIMD3<Float>] = []
    private var vel: [SIMD3<Float>] = []
    private var mass: [Float] = []
    private var home: [SIMD3<Float>] = []

    private var ia: [Int] = [], ib: [Int] = []
    private var k: [Float] = [], c: [Float] = [], give: [Float] = [], snap: [Float] = []
    private var rest: [Float] = [], orig: [Float] = []
    private(set) var alive: [Bool] = []
    private(set) var substeps = 4

    init(data: CarData, lift: Float = 0.6) {
        substeps = max(1, data.substeps)
        for n in data.nodes {
            let p = SIMD3<Float>(Float(n[0]), Float(n[1]) + lift, Float(n[2]))
            pos.append(p); home.append(p); vel.append(.zero); mass.append(Float(n[3]))
        }
        for b in data.beams {
            let a = Int(b[0]), bb = Int(b[1])
            let d = simd_distance(pos[a], pos[bb])
            ia.append(a); ib.append(bb)
            k.append(Float(b[2])); c.append(Float(b[3]))
            give.append(Float(b[4])); snap.append(Float(b[5]))
            rest.append(d); orig.append(d); alive.append(true)
        }
    }

    func reset(lift: Float = 0.6) {
        for i in pos.indices {
            pos[i] = home[i] + SIMD3<Float>(0, lift, 0); vel[i] = .zero
        }
        for i in rest.indices { rest[i] = orig[i]; alive[i] = true }
    }

    /// Advance one frame of `dt` seconds, split into the car's substeps.
    func step(dt: Float) {
        let h = dt / Float(substeps)
        for _ in 0..<substeps { substep(h) }
    }

    private func substep(_ h: Float) {
        var force = [SIMD3<Float>](repeating: .zero, count: pos.count)
        for i in pos.indices { force[i] = SIMD3<Float>(0, -9.81 * mass[i], 0) }

        for b in alive.indices where alive[b] {
            let a = ia[b], o = ib[b]
            let d = pos[o] - pos[a]
            let len = max(simd_length(d), 0.001)
            let u = d / len
            let relV = simd_dot(vel[o] - vel[a], u)
            let pull = u * (k[b] * (len - rest[b]) + c[b] * relV)
            force[a] += pull
            force[o] -= pull

            // Plastic drift once strain passes the yield point, like the plane solver.
            let strain = (len - rest[b]) / rest[b]
            if abs(strain) > give[b] {
                let limit = rest[b] * (1 + (strain > 0 ? give[b] : -give[b]))
                rest[b] += (len - limit) * 0.3
            }
            // Break the beam if it is stretched too far from its original length.
            if abs(len - orig[b]) / orig[b] > snap[b] || abs(strain) > 0.2 {
                alive[b] = false
            }
        }

        for i in pos.indices {
            vel[i] += force[i] / mass[i] * h
            pos[i] += vel[i] * h
            // Floor at y = 0 with a little bounce and friction.
            if pos[i].y < 0 {
                pos[i].y = 0
                if vel[i].y < 0 { vel[i].y = -vel[i].y * 0.2 }
                vel[i].x *= 0.9
                vel[i].z *= 0.9
            }
            for ob in obstacles {
                collide(&pos[i], &vel[i], with: ob)
            }
        }
    }

    /// Push a point out of an oriented box along the axis of least penetration,
    /// and remove the velocity going into the surface.
    private func collide(_ p: inout SIMD3<Float>, _ v: inout SIMD3<Float>, with box: OBB) {
        let d = p - box.center
        let local = SIMD3<Float>(simd_dot(d, box.axes[0]), simd_dot(d, box.axes[1]), simd_dot(d, box.axes[2]))
        let pen = box.half - SIMD3<Float>(abs(local.x), abs(local.y), abs(local.z))
        // Outside the box on any axis: no contact.
        if pen.x <= 0 || pen.y <= 0 || pen.z <= 0 { return }

        var axis = 0
        if pen.y < pen[axis] { axis = 1 }
        if pen.z < pen[axis] { axis = 2 }
        let sign: Float = local[axis] >= 0 ? 1 : -1
        let n = box.axes[axis] * sign

        p += n * pen[axis]
        let vn = simd_dot(v, n)
        if vn < 0 {
            // Bounce a little, and slow the sliding motion along the surface.
            v -= n * vn * 1.2
            v *= 0.97
        }
    }

    /// Beam endpoints for drawing, one pair per living beam.
    func livingBeamIndices() -> [Int32] {
        var out: [Int32] = []
        out.reserveCapacity(alive.count * 2)
        for b in alive.indices where alive[b] {
            out.append(Int32(ia[b])); out.append(Int32(ib[b]))
        }
        return out
    }
}
