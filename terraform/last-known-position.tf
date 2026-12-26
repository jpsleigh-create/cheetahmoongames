# ---------------------------------------------------------------------------
# Last Known Position saves its online games to a bucket of its own, so a
# restart or deploy doesn't lose them. It writes each game as one JSON file
# after every order, with a generation check so two instances can't overwrite
# each other (jpsleigh-create/last-known-position, cheetahmoon/game/src/store.js).
#
# It also holds the keys that sign the game's notifications, which the game
# makes itself, and the devices players turned notifications on for.
#
# Only last-known-position-run can write it; the home page can read it, for
# "Your games" (site.tf). It's a regional Standard bucket in us-east1, which
# the Cloud Storage free tier covers.
# ---------------------------------------------------------------------------

resource "google_storage_bucket" "last_known_position" {
  name     = "${var.project_name}-last-known-position"
  location = var.region
  project  = var.project_name

  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  # Every save rewrites a table's file, so its age is the time since the last
  # move. Tables untouched for 90 days are deleted. Only tables: the game also
  # keeps the keys that sign its notifications and the list of players'
  # devices here (config/), which must stay.
  lifecycle_rule {
    condition {
      age            = 90
      matches_prefix = ["tables/"]
    }
    action {
      type = "Delete"
    }
  }

  labels = {
    env       = var.env
    app       = "last-known-position"
    sensitive = "false"
  }
}

# Read, write, list and delete objects in this bucket only.
resource "google_storage_bucket_iam_member" "last_known_position_run" {
  bucket = google_storage_bucket.last_known_position.name
  role   = "roles/storage.objectUser"
  member = "serviceAccount:${module.game["last-known-position"].run_service_account}"
}
