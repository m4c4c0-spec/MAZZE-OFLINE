package com.mazze.offline_map

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.graphhopper.GHRequest
import com.graphhopper.GraphHopper
import com.graphhopper.config.Profile
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.mazze.gps/routing"
    private var hopper: GraphHopper? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "calculateRoute") {
                val startLat = call.argument<Double>("startLat") ?: 0.0
                val startLng = call.argument<Double>("startLng") ?: 0.0
                val endLat = call.argument<Double>("endLat") ?: 0.0
                val endLng = call.argument<Double>("endLng") ?: 0.0

                // Movemos el cálculo a un hilo secundario para no bloquear la UI nativa
                thread {
                    try {
                        val jsonResponse = JSONObject()

                        // A. SI EXISTE UN CACHE DE GRAPHHOPPER REAL (Comprado/Compilado)
                        val ghFolder = File(context.filesDir, "graph-cache")
                        if (ghFolder.exists()) {
                            if (hopper == null) {
                                hopper = GraphHopper() // Eliminado .forMobile() deprecado en v8
                                hopper!!.graphHopperLocation = ghFolder.absolutePath
                                hopper!!.setProfiles(Profile("car").setVehicle("car").setWeighting("fastest"))
                                hopper!!.importOrLoad()
                            }
                            
                            val req = GHRequest(startLat, startLng, endLat, endLng).setProfile("car")
                            val rsp = hopper!!.route(req)
                            
                            if (rsp.hasErrors()) throw rsp.errors[0]
                            
                            val path = rsp.best
                            jsonResponse.put("distance", path.distance)
                            jsonResponse.put("time", path.time)
                            
                            val points = JSONArray()
                            for (p in path.points) {
                                points.put(JSONArray(listOf(p.lon, p.lat)))
                            }
                            jsonResponse.put("points", points)

                            val instructions = JSONArray()
                            for (instr in path.instructions) {
                                instructions.put(instr.name ?: "Sigue recto") // Simplificado en API 8.0
                            }
                            jsonResponse.put("instructions", instructions)

                        } else {
                            // B. SIMULADOR NATIVO ANDROID (Mientras el usuario descarga el mapa PBF en PC)
                            jsonResponse.put("distance", 15420.5) // metros
                            jsonResponse.put("time", 1200000) // milisegundos
                            
                            val mockInstructions = JSONArray(listOf("Gira a la derecha en Av. Principal", "Mantente a la izquierda por 5km", "Llegada al destino"))
                            jsonResponse.put("instructions", mockInstructions)
                            
                            val mockPoints = JSONArray()
                            mockPoints.put(JSONArray(listOf(startLng, startLat)))
                            mockPoints.put(JSONArray(listOf(startLng + 0.01, startLat + 0.01)))
                            mockPoints.put(JSONArray(listOf(endLng, endLat)))
                            jsonResponse.put("points", mockPoints)
                        }

                        // Retornamos al Hilo Principal para responderle a Flutter
                        runOnUiThread {
                            result.success(jsonResponse.toString())
                        }

                    } catch (e: Exception) {
                        runOnUiThread {
                            result.error("ROUTING_ERROR", e.message, null)
                        }
                    }
                }
            } else {
                result.notImplemented()
            }
        }
    }
}
