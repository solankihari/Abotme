using System;
using System.Collections.Generic;
using System.Data.SqlClient;
using System.Linq;
using System.Text;
using System.Web;
using System.Web.Script.Serialization;
using System.Web.Services;
using System.Web.UI;
using System.Web.UI.WebControls;

namespace Samrt_location_alarm_system
{
    public partial class Ui_home : System.Web.UI.Page
    {
        // Get connection string from Web.config
        static string connStr = System.Configuration.ConfigurationManager.ConnectionStrings["MyConn"].ConnectionString;

        protected void Page_Load(object sender, EventArgs e)
        {
            if (!IsPostBack)
            {
                // Check for user cookie
                if (Request.Cookies["mycookie"] != null && Request.Cookies["mycookie"]["email"] != null)
                {
                    string userEmail = Request.Cookies["mycookie"]["email"];
                    lblEmail.Text = userEmail;
                    
                    // Load user profile picture and alarms
                    LoadUserData(userEmail);
                    LoadAlarms(userEmail);
                }
                else
                {
                    // Redirect to login if not authenticated
                    Response.Redirect("login_Ui.aspx");
                }
            }
        }

        private void LoadUserData(string email)
        {
            using (SqlConnection conn = new SqlConnection(connStr))
            {
                try
                {
                    conn.Open();
                    // Query to get the user's profile picture URL
                    string query = "SELECT PictureUrl FROM GoogleUsers WHERE Email = @Email";
                    using (SqlCommand cmd = new SqlCommand(query, conn))
                    {
                        cmd.Parameters.AddWithValue("@Email", email);
                        using (SqlDataReader reader = cmd.ExecuteReader())
                        {
                            if (reader.Read())
                            {
                                imgUser.ImageUrl = reader["PictureUrl"].ToString();
                            }
                            else
                            {
                                imgUser.ImageUrl = "~/images/default.png"; // Fallback image
                            }
                        }
                    }
                }
                catch (Exception ex)
                {
                    // Log error (optional)
                    System.Diagnostics.Debug.WriteLine("Error loading user data: " + ex.Message);
                    imgUser.ImageUrl = "~/images/default.png";
                }
            }
        }

        private void LoadAlarms(string email)
        {
            StringBuilder sb = new StringBuilder();
            using (SqlConnection conn = new SqlConnection(connStr))
            {
                try
                {
                    conn.Open();
                    // Updated query to fetch all necessary alarm data
                    string query = "SELECT AlarmId, AlarmName, TriggerDistanceKm, Latitude, Longitude FROM Alarms WHERE UserEmail = @Email ORDER BY DateCreated DESC";
                    using (SqlCommand cmd = new SqlCommand(query, conn))
                    {
                        cmd.Parameters.AddWithValue("@Email", email);
                        using (SqlDataReader reader = cmd.ExecuteReader())
                        {
                            if (!reader.HasRows)
                            {
                                AlarmsList.Text = "<p class='text-muted'>Your saved alarms will appear here.</p>";
                                return;
                            }
                            
                            sb.Append("<ul class='list-group'>");
                            while (reader.Read())
                            {
                                // Added a link around the alarm details to make it clickable
                                sb.AppendFormat(@"
                                    <li class='list-group-item list-group-item-action d-flex justify-content-between align-items-center' style='cursor:pointer;'>
                                        <div onclick='selectAlarm({2})'>
                                            <strong class='d-block'>{0}</strong>
                                            <small class='text-muted'>Distance: {1} km</small>
                                        </div>
                                        <button class='btn btn-sm btn-outline-danger' onclick='deleteAlarm({2}); event.stopPropagation(); return false;'>
                                            <i class='fas fa-trash-alt'></i> Delete
                                        </button>
                                    </li>", 
                                    HttpUtility.HtmlEncode(reader["AlarmName"]), 
                                    reader["TriggerDistanceKm"], 
                                    reader["AlarmId"]);
                            }
                            sb.Append("</ul>");
                        }
                    }
                    AlarmsList.Text = sb.ToString();
                }
                catch (Exception ex)
                {
                    System.Diagnostics.Debug.WriteLine("Error loading alarms: " + ex.Message);
                    AlarmsList.Text = "<div class='alert alert-danger'>Could not load alarms.</div>";
                }
            }
        }

        [WebMethod]
        public static string GetAlarmDetails(int alarmId)
        {
            string userEmail = HttpContext.Current.Request.Cookies["mycookie"]?["email"];
            if (string.IsNullOrEmpty(userEmail))
            {
                // Not authenticated
                return null; 
            }

            using (SqlConnection conn = new SqlConnection(connStr))
            {
                try
                {
                    conn.Open();
                    string query = "SELECT Latitude, Longitude, TriggerDistanceKm FROM Alarms WHERE AlarmId = @AlarmId AND UserEmail = @UserEmail";
                    using (SqlCommand cmd = new SqlCommand(query, conn))
                    {
                        cmd.Parameters.AddWithValue("@AlarmId", alarmId);
                        cmd.Parameters.AddWithValue("@UserEmail", userEmail);
                        using (SqlDataReader reader = cmd.ExecuteReader())
                        {
                            if (reader.Read())
                            {
                                var alarmData = new {
                                    lat = (decimal)reader["Latitude"],
                                    lng = (decimal)reader["Longitude"],
                                    distance = (decimal)reader["TriggerDistanceKm"]
                                };
                                // Serialize the anonymous object to a JSON string
                                return new JavaScriptSerializer().Serialize(alarmData);
                            }
                        }
                    }
                }
                catch(Exception ex)
                {
                    System.Diagnostics.Debug.WriteLine("Error getting alarm details: " + ex.Message);
                }
            }
            return null; // Return null if not found or on error
        }

        [WebMethod]
        public static string SaveAlarm(string alarmName, string locationCoords, string triggerType, double distance)
        {
            string userEmail = HttpContext.Current.Request.Cookies["mycookie"]?["email"];

            if (string.IsNullOrEmpty(userEmail))
            {
                return "{ \"status\": \"error\", \"message\": \"Authentication failed. Please log in again.\" }";
            }

            var coords = locationCoords.Split(',').Select(s => s.Trim()).ToArray();
            if (coords.Length != 2)
            {
                return "{ \"status\": \"error\", \"message\": \"Invalid location coordinates.\" }";
            }
            decimal latitude = decimal.Parse(coords[0]);
            decimal longitude = decimal.Parse(coords[1]);

            using (SqlConnection conn = new SqlConnection(connStr))
            {
                try
                {
                    conn.Open();
                    string query = @"INSERT INTO Alarms 
                                     (UserEmail, AlarmName, Latitude, Longitude, TriggerDistanceKm, TriggerCondition) 
                                     VALUES (@UserEmail, @AlarmName, @Latitude, @Longitude, @TriggerDistanceKm, @TriggerCondition)";
                    using (SqlCommand cmd = new SqlCommand(query, conn))
                    {
                        cmd.Parameters.AddWithValue("@UserEmail", userEmail);
                        cmd.Parameters.AddWithValue("@AlarmName", alarmName);
                        cmd.Parameters.AddWithValue("@Latitude", latitude);
                        cmd.Parameters.AddWithValue("@Longitude", longitude);
                        cmd.Parameters.AddWithValue("@TriggerDistanceKm", distance);
                        cmd.Parameters.AddWithValue("@TriggerCondition", triggerType);
                        
                        cmd.ExecuteNonQuery();
                    }
                    return "{ \"status\": \"success\", \"message\": \"Alarm saved successfully!\" }";
                }
                catch (Exception ex)
                {
                    System.Diagnostics.Debug.WriteLine("Error saving alarm: " + ex.Message);
                    return "{ \"status\": \"error\", \"message\": \"An error occurred while saving the alarm.\" }";
                }
            }
        }

        [WebMethod]
        public static string DeleteAlarm(int alarmId)
        {
            string userEmail = HttpContext.Current.Request.Cookies["mycookie"]?["email"];

             if (string.IsNullOrEmpty(userEmail))
            {
                return "{ \"status\": \"error\", \"message\": \"Authentication failed.\" }";
            }

            using (SqlConnection conn = new SqlConnection(connStr))
            {
                try
                {
                    conn.Open();
                    string query = "DELETE FROM Alarms WHERE AlarmId = @AlarmId AND UserEmail = @UserEmail";
                    using (SqlCommand cmd = new SqlCommand(query, conn))
                    {
                        cmd.Parameters.AddWithValue("@AlarmId", alarmId);
                        cmd.Parameters.AddWithValue("@UserEmail", userEmail);
                        
                        int rowsAffected = cmd.ExecuteNonQuery();

                        if(rowsAffected > 0)
                            return "{ \"status\": \"success\", \"message\": \"Alarm deleted!\" }";
                        else
                             return "{ \"status\": \"error\", \"message\": \"Alarm not found or unauthorized.\" }";
                    }
                }
                catch (Exception ex)
                {
                     System.Diagnostics.Debug.WriteLine("Error deleting alarm: " + ex.Message);
                     return "{ \"status\": \"error\", \"message\": \"Error deleting alarm.\" }";
                }
            }
        }
    }
}

