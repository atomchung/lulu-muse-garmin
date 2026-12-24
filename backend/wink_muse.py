"""What Lulu can show. Wrist Core builds the relay and the tool for Muse from this."""

REF = 'lulu-main'
FACE = dict(
    target='Lulu', ref=REF, label='水豚嚕嚕', moods=True, text=20, choice=3, replies=True, more=90, hold=8,
    # Lulu plays each one once and sits down again, also when the mood goes on all day.
    actions=dict(sit='Sits and dozes, blinks, tilts its head and sways. The everyday pose.',
                 walk='Takes small steady steps, then sits down again.',
                 dislike='Gives an unimpressed look.', happy='Bounces with a delighted smile.',
                 cool='Strikes a cheeky, confident pose.', stomp='Stamps in frustration.',
                 wave='Waves a friendly hello.', sad='Droops with a hurt expression.',
                 sleep='Settles down for a nap and gets up again.'),
    gestures=dict(greet=dict(action='wave'), tease=dict(action='cool'), celebrate=dict(action='happy'),
                  relax=dict(action='sit'), leave=dict(action='walk')))
