import SceneKit
import simd

final class TrailMeshBuilder {
    static func build(from points: [SIMD3<Float>], width: Float = Constants.trailWidth, height: Float = Constants.trailHeight) -> SCNGeometry? {
        guard points.count >= 2 else { return nil }

        var vertices: [SCNVector3] = []
        var normals: [SCNVector3] = []
        var indices: [Int32] = []
        vertices.reserveCapacity(points.count * 4)
        normals.reserveCapacity(points.count * 4)
        indices.reserveCapacity(points.count * 6)

        let halfW = width / 2.0

        for i in 0..<points.count {
            let p = points[i]
            let next = i + 1 < points.count ? points[i + 1] : points[i]
            let prev = i > 0 ? points[i - 1] : points[i]

            let dir: SIMD3<Float>
            if i == points.count - 1 {
                let d = p - prev
                let len = simd_length(d)
                dir = len > 0 ? d / len : SIMD3<Float>(0, 0, 1)
            } else {
                let d = next - p
                let len = simd_length(d)
                dir = len > 0 ? d / len : SIMD3<Float>(0, 0, 1)
            }

            let right = SIMD3<Float>(-dir.z, 0, dir.x)

            let baseY = p.y
            let topY = baseY + height

            let lx = p.x - right.x * halfW
            let lz = p.z - right.z * halfW
            let rx = p.x + right.x * halfW
            let rz = p.z + right.z * halfW

            // 4 vertices per segment point: bottom-left, bottom-right, top-left, top-right
            let baseIndex = Int32(i * 4)

            vertices.append(SCNVector3(lx, baseY, lz))  // bottom-left
            vertices.append(SCNVector3(rx, baseY, rz))  // bottom-right
            vertices.append(SCNVector3(lx, topY,  lz))  // top-left
            vertices.append(SCNVector3(rx, topY,  rz))  // top-right

            let up = SCNVector3(0, 1, 0)
            normals.append(contentsOf: [up, up, up, up])

            if i > 0 {
                let prev4 = baseIndex - 4
                // Bottom face omitted intentionally — never visible from overhead camera
                // Top face quad: prev top-left, prev top-right, cur top-left, cur top-right
                indices.append(contentsOf: [
                    prev4 + 2, prev4 + 3, baseIndex + 2,
                    prev4 + 3, baseIndex + 3, baseIndex + 2
                ])
                // Front face (right side)
                indices.append(contentsOf: [
                    prev4 + 1, prev4 + 3, baseIndex + 1,
                    prev4 + 3, baseIndex + 3, baseIndex + 1
                ])
                // Left side
                indices.append(contentsOf: [
                    prev4 + 2, prev4 + 0, baseIndex + 2,
                    prev4 + 0, baseIndex + 0, baseIndex + 2
                ])
            }
        }

        guard !vertices.isEmpty, !indices.isEmpty else { return nil }

        let vertexSource = SCNGeometrySource(vertices: vertices)
        let normalSource = SCNGeometrySource(normals: normals)
        let element = SCNGeometryElement(indices: indices, primitiveType: .triangles)

        return SCNGeometry(sources: [vertexSource, normalSource], elements: [element])
    }
}
