<%@ Page Language="C#" AutoEventWireup="true" CodeBehind="Ui_home.aspx.cs" Inherits="Samrt_location_alarm_system.Ui_home" %>

<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Smart Location Alarm Dashboard (OpenLayers)</title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/ol@v9.2.4/ol.css">
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/5.15.3/css/all.min.css">


    <style>
        #map {
            height: 85vh;
            width: 100%;
            position: relative; /* Needed for overlay buttons */
        }
        .main-container {
            padding-top: 1rem;
        }
        .btn-outline-danger:hover i {
            color: white;
        }
        .list-group-item-action:hover {
            background-color: #f8f9fa;
        }
        /* Style for the recenter button on the map */
        #recenterBtn {
            position: absolute;
            bottom: 20px;
            right: 20px;
            z-index: 1000;
        }
    </style>
</head>
<body>
    <form id="form1" runat="server">
        <asp:ScriptManager ID="ScriptManager1" runat="server" EnablePageMethods="true"></asp:ScriptManager>

        <nav class="navbar navbar-expand-lg navbar-dark bg-dark">
            <div class="container-fluid">
                <a class="navbar-brand" href="#">
                    <img src="Img/modified.png" style="height: 50px; width: 50px" alt="Logo">
                    Smart Location Alarm
                </a>
                <div class="ms-auto d-flex align-items-center">
                    <asp:Label ID="lblEmail" runat="server" CssClass="text-light me-3" />
                    <asp:Image ID="imgUser" runat="server" Width="40px" Height="40px" CssClass="rounded-circle" />
                </div>
            </div>
        </nav>

        <main class="container-fluid main-container">
            <div class="row">
                <div class="col-md-8">
                    <div id="map" class="rounded shadow">
                         <!-- Recenter button will be placed here over the map -->
                        <button id="recenterBtn" type="button" class="btn btn-light btn-lg shadow" onclick="recenterMap()" title="Recenter on my location">
                            <i class="fas fa-crosshairs"></i>
                        </button>
                    </div>
                </div>

                <div class="col-md-4">
                    <div class="card shadow mb-3">
                        <div class="card-body">
                            <h5 class="card-title">Search Location</h5>
                            <div class="input-group">
                                <input type="text" id="searchInput" class="form-control" placeholder="e.g., Iscon Temple, Ahmedabad">
                                <button style="color:azure;" class="btn btn-outline-secondary btn-primary"  type="button" onclick="searchLocation()">Search</button>
                            </div>
                        </div>
                    </div>

                    <div class="card shadow mb-3">
                        <div class="card-body">
                            <h5 class="card-title">Set Alarm Distance</h5>
                            <div class="row g-3 align-items-center">
                                <div class="col-auto">
                                    <label for="distanceInput" class="col-form-label">Distance (km):</label>
                                </div>
                                <div class="col-auto">
                                    <input type="number" id="distanceInput" class="form-control" value="1" step="0.1" min="0.1">
                                </div>
                                <div class="col-auto">
                                    <button onclick="setAlarmDistance()" class="btn btn-success">Set</button>
                                </div>
                            </div>
                            <div class="mt-2">
                                <span id="currentDistance" class="text-success fw-bold"></span>
                            </div>
                        </div>
                    </div>

                    <div class="d-grid gap-2 mb-3">
                        <button type="button" class="btn btn-primary btn-lg" data-bs-toggle="modal" data-bs-target="#addAlarmModal">
                            Add New Alarm
                        </button>
                    </div>

                    <!-- Navigation Button (initially hidden) -->
                    <div class="d-grid gap-2 mb-3">
                        <button id="startNavigationBtn" type="button" class="btn btn-info btn-lg" style="display: none;" onclick="startNavigation()">
                           <i class="fas fa-route"></i> Follow Route
                        </button>
                    </div>

                    <div class="card">
                        <h5 class="card-header">My Alarms</h5>
                        <div class="card-body" style="max-height: 250px; overflow-y: auto;">
                            <asp:Literal ID="AlarmsList" runat="server" />
                        </div>
                    </div>

                    <div id="geoStatus" class="alert alert-warning mt-3" style="display: none;"></div>
                </div>
            </div>
        </main>

        <div class="modal fade" id="addAlarmModal" tabindex="-1" aria-labelledby="addAlarmModalLabel" aria-hidden="true">
            <div class="modal-dialog">
                <div class="modal-content">
                    <div class="modal-header">
                        <h5 class="modal-title" id="addAlarmModalLabel">Create a New Location Alarm</h5>
                        <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
                    </div>
                    <div class="modal-body">
                        <div class="mb-3">
                            <label for="alarmName" class="form-label">Alarm Name</label>
                            <input type="text" class="form-control" id="alarmName" placeholder="e.g., Pick up groceries">
                        </div>
                        <div class="mb-3">
                            <label for="locationCoords" class="form-label">Location (set by clicking or searching)</label>
                            <input type="text" class="form-control" id="locationCoords" placeholder="Click map or search to set a location" readonly>
                        </div>
                        <div class="mb-3">
                            <label for="triggerType" class="form-label">Trigger Condition</label>
                            <select class="form-select" id="triggerType">
                                <option value="enter" selected>When I Enter The Area</option>
                                <option value="exit">When I Exit The Area</option>
                            </select>
                        </div>
                        <div id="modalAlert" class="alert alert-danger" style="display:none;"></div>
                    </div>
                    <div class="modal-footer">
                        <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Close</button>
                        <button type="button" class="btn btn-primary" onclick="saveAlarm()">Save Alarm</button>
                    </div>
                </div>
            </div>
        </div>

        <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
        <script src="https://cdn.jsdelivr.net/npm/ol@v9.2.4/dist/ol.js"></script>

        <script>
            // --- Global Variables ---
            let map, vectorSource, userFeature, destinationFeature, alarmCircleFeature, routeFeature;
            let userLat, userLng, destinationLat, destinationLng;
            let alarmDistance = 1; // Default alarm distance in km
            let alarmTriggered = false;
            let addAlarmModalInstance;
            let isNavigating = false; // Flag to check if we are in "navigation" mode

            // --- Page Methods (ASP.NET AJAX) ---
            function saveAlarm() {
                const name = document.getElementById('alarmName').value;
                const coords = document.getElementById('locationCoords').value;
                const type = document.getElementById('triggerType').value;
                const modalAlert = document.getElementById('modalAlert');

                if (!name || !coords) {
                    modalAlert.innerText = 'Please provide an alarm name and set a location on the map.';
                    modalAlert.style.display = 'block';
                    return;
                }
                modalAlert.style.display = 'none';

                PageMethods.SaveAlarm(name, coords, type, alarmDistance, onSaveSuccess, onSaveError);
            }

            function onSaveSuccess(response) {
                const result = JSON.parse(response);
                if (result.status === "success") {
                    addAlarmModalInstance.hide();
                    location.reload();
                } else {
                    document.getElementById('modalAlert').innerText = result.message;
                    document.getElementById('modalAlert').style.display = 'block';
                }
            }

            function onSaveError(error) {
                const alertEl = document.getElementById('modalAlert');
                if (alertEl) {
                    alertEl.innerText = 'A server error occurred: ' + error.get_message();
                    alertEl.style.display = 'block';
                } else {
                    alert('An unexpected error occurred.');
                }
            }

            function deleteAlarm(alarmId) {
                if (confirm('Are you sure you want to delete this alarm?')) {
                    PageMethods.DeleteAlarm(alarmId, onDeleteSuccess, onSaveError);
                }
            }

            function onDeleteSuccess(response) {
                const result = JSON.parse(response);
                if (result.status === "success") {
                    location.reload();
                } else {
                    alert(result.message);
                }
            }

            function selectAlarm(alarmId) {
                isNavigating = false; // Reset navigation on new alarm selection
                document.getElementById('startNavigationBtn').innerText = 'Follow Route';
                PageMethods.GetAlarmDetails(alarmId, onGetAlarmSuccess, onSaveError);
            }

            function onGetAlarmSuccess(response) {
                if (response) {
                    const data = JSON.parse(response);
                    const lonLat = [data.lng, data.lat];
                    alarmDistance = data.distance;

                    // Update UI and map
                    document.getElementById("distanceInput").value = alarmDistance;
                    document.getElementById("currentDistance").innerText = `Alarm is active at ${alarmDistance} km.`;
                    updateDestination(lonLat);
                    map.getView().animate({
                        center: ol.proj.fromLonLat(lonLat),
                        zoom: 15,
                        duration: 1000
                    });

                    // Show navigation button
                    document.getElementById('startNavigationBtn').style.display = 'block';
                }
            }

            function startNavigation() {
                isNavigating = !isNavigating; // Toggle navigation mode
                const btn = document.getElementById('startNavigationBtn');

                if (isNavigating) {
                    btn.innerHTML = '<i class="fas fa-stop-circle"></i> Stop Following';
                    btn.classList.remove('btn-info');
                    btn.classList.add('btn-warning');
                    recenterMap(); // Center map on user when navigation starts
                } else {
                    btn.innerHTML = '<i class="fas fa-route"></i> Follow Route';
                    btn.classList.remove('btn-warning');
                    btn.classList.add('btn-info');
                }
            }

            function recenterMap() {
                if (userFeature) {
                    map.getView().animate({
                        center: userFeature.getGeometry().getCoordinates(),
                        zoom: 17, // Zoom in closer for navigation
                        duration: 800
                    });
                } else {
                    alert("Your current location is not available yet.");
                }
            }


            // --- Map and Geolocation Functions ---
            async function searchLocation() {
                const query = document.getElementById('searchInput').value;
                if (!query) {
                    alert('Please enter a location to search.');
                    return;
                }
                // MODIFIED: Added email parameter for Nominatim usage policy
                const url = `https://nominatim.openstreetmap.org/search?q=${encodeURIComponent(query)}&format=json&limit=1&email=your-email@example.com`;
                try {
                    const response = await fetch(url);
                    const data = await response.json();
                    if (data.length > 0) {
                        const firstResult = data[0];
                        const coords = [parseFloat(firstResult.lon), parseFloat(firstResult.lat)];
                        map.getView().animate({
                            center: ol.proj.fromLonLat(coords),
                            zoom: 15,
                            duration: 1500
                        });
                        updateDestination(coords);
                    } else {
                        alert('Location not found. Please try again.');
                    }
                } catch (error) {
                    console.error('Error during geocoding:', error);
                    alert('There was an error searching for the location.');
                }
            }

            function setAlarmDistance() {
                const input = document.getElementById("distanceInput").value;
                if (input && parseFloat(input) > 0) {
                    alarmDistance = parseFloat(input);
                    document.getElementById("currentDistance").innerText = `Alarm is active at ${alarmDistance} km.`;
                    if (destinationFeature) {
                        drawAlarmCircle([destinationLng, destinationLat], alarmDistance);
                    }
                    alarmTriggered = false;
                } else {
                    alert("Please enter a valid distance greater than 0.");
                }
            }

            function drawAlarmCircle(centerCoords, radiusKm) {
                if (alarmCircleFeature) {
                    vectorSource.removeFeature(alarmCircleFeature);
                }
                const circleGeometry = new ol.geom.Circle(
                    ol.proj.fromLonLat(centerCoords),
                    radiusKm * 1000
                );
                alarmCircleFeature = new ol.Feature(circleGeometry);
                alarmCircleFeature.setStyle(new ol.style.Style({
                    stroke: new ol.style.Stroke({ color: 'rgba(255, 0, 0, 0.8)', width: 2 }),
                    fill: new ol.style.Fill({ color: 'rgba(255, 0, 0, 0.25)' })
                }));
                vectorSource.addFeature(alarmCircleFeature);
            }

            function updateDestination(coordsLonLat) {
                const mapCoords = ol.proj.fromLonLat(coordsLonLat);
                destinationLng = coordsLonLat[0];
                destinationLat = coordsLonLat[1];
                document.getElementById('locationCoords').value = `${destinationLat.toFixed(6)}, ${destinationLng.toFixed(6)}`;

                if (destinationFeature) {
                    destinationFeature.getGeometry().setCoordinates(mapCoords);
                } else {
                    destinationFeature = new ol.Feature({
                        geometry: new ol.geom.Point(mapCoords)
                    });
                    const iconStyle = new ol.style.Style({
                        image: new ol.style.Icon({
                            anchor: [0.5, 1],
                            scale: 1.5,
                            src: 'data:image/svg+xml;charset=UTF-8,<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path fill="%23D93E30" d="M12 2C8.13 2 5 5.13 5 9c0 5.25 7 13 7 13s7-7-7-7zm0 9.5c-1.38 0-2.5-1.12-2.5-2.5s1.12-2.5 2.5-2.5 2.5 1.12 2.5 2.5-1.12 2.5-2.5 2.5z"/></svg>'
                        })
                    });
                    destinationFeature.setStyle(iconStyle);
                    vectorSource.addFeature(destinationFeature);
                }
                drawAlarmCircle(coordsLonLat, alarmDistance);
                drawRoute();
                alarmTriggered = false;
                document.getElementById('startNavigationBtn').style.display = 'block';
            }

            async function drawRoute() {
                if (!userFeature || !destinationFeature) return;
                const startCoords = ol.proj.toLonLat(userFeature.getGeometry().getCoordinates());
                const endCoords = ol.proj.toLonLat(destinationFeature.getGeometry().getCoordinates());
                const url = `https://router.project-osrm.org/route/v1/driving/${startCoords[0]},${startCoords[1]};${endCoords[0]},${endCoords[1]}?overview=full&geometries=geojson`;
                try {
                    const response = await fetch(url);
                    const json = await response.json();
                    if (json.routes && json.routes.length > 0) {
                        const format = new ol.format.GeoJSON();
                        const route = format.readFeature(json.routes[0].geometry, {
                            dataProjection: 'EPSG:4326',
                            featureProjection: 'EPSG:3857'
                        });
                        const routeStyle = new ol.style.Style({
                            stroke: new ol.style.Stroke({ width: 6, color: '#4285F4' })
                        });
                        if (routeFeature) vectorSource.removeFeature(routeFeature);
                        routeFeature = route;
                        routeFeature.setStyle(routeStyle);
                        vectorSource.addFeature(routeFeature);
                    }
                } catch (error) {
                    console.error("Error fetching route:", error);
                }
            }

            function initMap() {
                vectorSource = new ol.source.Vector();
                const vectorLayer = new ol.layer.Vector({ source: vectorSource });

                const rasterLayer = new ol.layer.Tile({
                    source: new ol.source.OSM({
                        url: 'https://{a-c}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                        attributions: [
                            '© <a href="https://www.openstreetmap.org/copyright" target="_blank">OpenStreetMap</a> contributors'
                        ]
                    })
                });

                map = new ol.Map({
                    target: 'map',
                    layers: [rasterLayer, vectorLayer],
                    view: new ol.View({
                        center: ol.proj.fromLonLat([72.5714, 23.0225]),
                        zoom: 12
                    }),
                    // MODIFIED: The 'controls' property is removed. 
                    // Default controls (zoom, attribution) are added automatically in new OpenLayers versions.
                });
                setAlarmDistance();

                if (navigator.geolocation) {
                    navigator.geolocation.watchPosition(
                        function (position) {
                            document.getElementById('geoStatus').style.display = 'none';
                            userLat = position.coords.latitude;
                            userLng = position.coords.longitude;
                            const userCoords = [userLng, userLat];
                            const mapCoords = ol.proj.fromLonLat(userCoords);

                            if (!userFeature) {
                                userFeature = new ol.Feature({ geometry: new ol.geom.Point(mapCoords) });
                                userFeature.setStyle(new ol.style.Style({
                                    image: new ol.style.Circle({
                                        radius: 7,
                                        fill: new ol.style.Fill({ color: '#4285F4' }),
                                        stroke: new ol.style.Stroke({ color: 'white', width: 2 })
                                    })
                                }));
                                vectorSource.addFeature(userFeature);
                            } else {
                                userFeature.getGeometry().setCoordinates(mapCoords);
                            }

                            if (isNavigating) {
                                map.getView().setCenter(mapCoords);
                            }

                            if (destinationLat && destinationLng && !alarmTriggered) {
                                const dist = calculateDistance(userLat, userLng, destinationLat, destinationLng);
                                if (dist <= alarmDistance) {
                                    alarmTriggered = true;
                                    alert(`🚨 ALARM! You are within ${alarmDistance} km of your destination!`);
                                }
                            }
                            drawRoute();
                        },
                        function (error) {
                            const statusEl = document.getElementById('geoStatus');
                            statusEl.innerText = 'Live location is unavailable. You can still search and set alarms manually.';
                            statusEl.style.display = 'block';
                        },
                        { enableHighAccuracy: true }
                    );
                } else {
                    const statusEl = document.getElementById('geoStatus');
                    statusEl.innerText = 'Geolocation is not supported by this browser.';
                    statusEl.style.display = 'block';
                }

                map.on("click", function (evt) {
                    const clickedCoords = ol.proj.toLonLat(evt.coordinate);
                    updateDestination(clickedCoords);
                });
            }

            function calculateDistance(lat1, lon1, lat2, lon2) {
                const R = 6371;
                const dLat = (lat2 - lat1) * (Math.PI / 180);
                const dLon = (lon2 - lon1) * (Math.PI / 180);
                const a = Math.sin(dLat / 2) * Math.sin(dLat / 2) + Math.cos(lat1 * (Math.PI / 180)) * Math.cos(lat2 * (Math.PI / 180)) * Math.sin(dLon / 2) * Math.sin(dLon / 2);
                const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
                return R * c;
            }

            window.onload = function () {
                initMap();
                const addAlarmModalEl = document.getElementById('addAlarmModal');
                addAlarmModalInstance = new bootstrap.Modal(addAlarmModalEl);

                addAlarmModalEl.addEventListener('hidden.bs.modal', function (event) {
                    document.getElementById('alarmName').value = '';
                    document.getElementById('modalAlert').style.display = 'none';
                });
            };
        </script>
        
    </form>
</body>
</html>

