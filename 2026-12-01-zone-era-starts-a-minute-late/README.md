# A `Time.Zone` era takes effect a minute after its `start`

`Time.customZone -300 [ { start = 29549220, offset = -240 } ]` is New York with
summer time from 2026-03-08 07:00 UTC. At 07:00:00 and 07:00:30 UTC the zone
still answers standard time, 02:00, and only from 07:01 does it answer 03:01:
for the whole minute an era starts at, the era before it holds. The era's
`start` is documented as "the beginning of this Era". The test is
`era.start < posixMinutes`, where `<=` is meant; the same line in `elm/time` is
`elm/time#7`, open since 2018.

    ./run.sh

prints each instant, what it answers and what is expected.
