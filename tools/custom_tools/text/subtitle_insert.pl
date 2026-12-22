#!/usr/bin/perl

use strict;
use FindBin;
use lib "$FindBin::Bin/../lib";
use List::Util qw(min max);
use SUBF qw(read_file_raw write_file_raw subf_read subf_build);

chdir("$FindBin::Bin/../..") or die "Subtitle build failed: $!\n";

my $script_file = "custom_tools/text/subtitles.txt";
my $bgm_file = "custom_tools/text/bgm_subtitles.txt";
my $lip_file = "custom_tools/text/lip_sync.txt";
my $font_file = "custom_tools/text/font/ark-pixel-12px-proportional-latin.bdf";
my $original = "disc_image_original_extracted";
my $patched = "disc_image_patched_extracted";
my $output = $patched . "/SINArt/Subtitles";
my $replaced = $patched . "/SINArt/Game_Bg.IMAG";
my $max_width = 256;
my $baseline = 219;
my $pitch = 14;
my @raise = (0, 184, 14, 14, 0, 184, 0, 0);
my $match_baseline = 32;
my %board_centre = ("P1" => 108, "P2" => 212);
my ($safe_left, $safe_right) = (16, 304);
my $map_lift = 4;
my %character_bank = map { $_ => 1 } qw(SIN SIRO HIRO MISA MASA KAZA NENE YOSI MATU PAZU);
my $shin_chan_call = "S-11";
my $bgm_latency = 0;
my $lip_lead = 3;
my $lip_code = pack("H*", "ea000080eaffffffe92d400fe594004ce594109ce15000010a00000ce584009ce3a02000e58420a4e58420ace58420b4e58420bce58420c4e3500000159420901084200217922100e5842098e58420a0e59420a0e35200000a00000fe594003ce5941050e0400001e7943002e37300010a000008e15008233a000006e1a01803e1a01821e58410a4e1a01823e58410a8e2822004eafffff3e58420a0e5941044e2811805e5912db0e5913dc8e591cdace59400cce35300231a00001be35200020a000019e35c00231a000001e35200011a000015e35000020a000016e594303ce350000003830001058400cc0a000011e0433000e3530f962a000008e2811b05e59130d4e243c004e35c00028a000003e353000413a03005158130d4ea000005e3a00002e58400ccea000002e350000013a00000158400cce5942044e2822805e594003ce5941000e5923db0e3530001135300201a000004e3510000a5943008a3530000058400d4ea00000de59430d4e35300000a00000ae3a0c000e584c0d4e594c008e3510000a15c00031a000004e594c0d8e040c00ce24cc002e083300ce5843008e58400d8e5940000e59430d0e15000031a000009e5923c48e592cc4ce353000013a03001e35c000013a0c001e153000c128000011080000315840000e5923cd4e35300081a000005e5943080e594c084e3530000135c000013e0300015843000e8bd800fe92d4be1e59d5020e59d6024e595700ce1a01125e2011003e0841181e59120ace59180b0e15200070a00001ce58170ace3a08000e58180b0e35700403a000053e35706022a000051e5972010e35200403a00004ee35206022a00004ce2422020e892000ce5949094e0849009e599c000e35c00000a000045e15c00020599c004015c00030599c00c0597e000015e0c2c128990141afffff4e0498004e58180b0e35800000a000039e0848008e5951004e5952010e0811081e7921101e5972000e151000223a01000e35100078a00002fe598300ce3a02001e1a02112e203c8ffe112082c0a000029e594c0a4e598e008e11c000e0a00000be594103ce5942050e0411002e59420a8e0411002e1a011a1e2011007e1a01101e5982010e1a01132e201100fea000001e11204231203100fe597200ce0822201e5922008e5963008e15200030a000011e1a00007e1a02006e5968000e2863010e89302a0e596b024e594c044e28cca1fe28ccd2ae1a0e00fe1a0f00ce5961000e2088102e1811008e5861000e2863010e88302a0e586b024e8bd8be1");
my $bgm_table = 0x52A24;
my $bgm_entry = 0x46;
my $outline = 0x0421;
my $fill = 0x7FFF;
my @cheat_lines = ("CHEAT: WIN (3)", "CHEAT: WIN (2)", "CHEAT: WIN (1)", "CHEAT: LOSE (3)", "CHEAT: LOSE (2)", "CHEAT: LOSE (1)", "CHEAT: OFF");
my $cheat_baseline = 32;
my ($cheat_left, $cheat_right) = (56, 160);
my $allow_missing = grep { $_ eq "--allow-missing" } @ARGV;

die "Subtitle build failed: " . $patched . " is missing, run _01 first\n" if(!-f $patched . "/launchme");

print "\nBuilding subtitles...\n\n";

my $font = font_read($font_file);
my $lengths = clip_lengths($original . "/SE");
my @blocks = script_read($script_file);
my (%glyph_index, @glyphs, @lines, @names, %line_of);
my $call_line = 0xFFFFFFFE;

foreach my $block (@blocks)
{
	my $text = $block->{'EN'};

	if($text eq "")
	{
		die "Subtitle build failed: " . $block->{'clip'} . " has no EN line\n" if(!$allow_missing);
		next;
	}

	next if($text eq "=SKIP");

	die "Subtitle build failed: unknown clip " . $block->{'clip'} . "\n" if(!defined($lengths->{$block->{'clip'}}));

	my @banks = split(/,/, $block->{'bank'} // "");
	my @places = (grep { $character_bank{$_} } @banks) ? ("P1", "P2") : (grep { $_ eq "SE_COM" } @banks) ? ("match") : (grep { $_ eq "MAP_SE" } @banks) ? ("map") : ("");

	@places = ("match", "P1", "P2") if($block->{'clip'} eq $shin_chan_call);

	my $first = $places[0] . "\t" . $text;

	if(!exists($line_of{$first}))
	{
		foreach my $place (@places)
		{
			$line_of{$place . "\t" . $text} = scalar(@lines);
			push(@lines, { 'Text' => $text, 'Frames' => 0, 'Place' => $place });
		}
	}

	my $frames = hold_frames($text, $lengths->{$block->{'clip'}}, $block->{'hold'});

	foreach my $place (@places)
	{
		my $line = $lines[$line_of{$place . "\t" . $text}];

		$line->{'Frames'} = $frames if($frames > $line->{'Frames'});
	}

	push(@names, [$block->{'clip'} . ".aifc", $line_of{$first} | (scalar(@places) == 2 ? 0x100 : 0)]);

	$call_line = $line_of{$first} if($block->{'clip'} eq $shin_chan_call);
}

die "Subtitle build failed: more than 254 sound effect subtitle lines\n" if(scalar(@lines) > 254);

my @tracks = -f $bgm_file ? bgm_read($bgm_file) : ();
my $cue_count = 0;

foreach my $track (@tracks)
{
	my $previous = -1;

	foreach my $cue (@{$track->{'Cues'}})
	{
		my $text = $cue->{'EN'} // "";

		die "Subtitle build failed: " . $track->{'Name'} . " cue at " . $cue->{'Start'} . " has no EN line\n" if($text eq "");
		die "Subtitle build failed: " . $track->{'Name'} . " cue at " . $cue->{'Start'} . " is out of order\n" if($cue->{'Start'} < $previous || $cue->{'End'} <= $cue->{'Start'});

		$previous = $cue->{'Start'};

		if(!exists($line_of{"\t" . $text}))
		{
			$line_of{"\t" . $text} = scalar(@lines);
			push(@lines, { 'Text' => $text, 'Frames' => 0, 'Place' => "" });
		}

		$cue->{'Line'} = $line_of{"\t" . $text};
		$cue_count ++;
	}
}

my $cheat_first = scalar(@lines);

push(@lines, { 'Text' => $_, 'Frames' => 0, 'Cheat' => 1, 'Place' => "" }) foreach (@cheat_lines);

my %track_of = map { $_->{'Name'} => $_ } @tracks;
my @bgm_index = (0) x 129;
my @lip_index = (0) x 129;
my ($poses, $voices, $speakers) = -f $lip_file ? lip_read($lip_file) : ([], {}, {});
my $executable = read_file_raw($original . "/launchme");

for(my $index = 0; $index < 128; $index ++)
{
	my ($name) = unpack("Z32", substr($executable, $bgm_table + $index * $bgm_entry, 32));

	last if($name !~ m{^BGM/(.+)$});

	$bgm_index[$index + 1] = $track_of{$1} if(exists($track_of{$1}));
	$lip_index[$index + 1] = $1 if(exists($voices->{$1}));
	$track_of{$1}->{'Used'} = 1 if(exists($track_of{$1}));
}

foreach my $track (@tracks)
{
	die "Subtitle build failed: " . $track->{'Name'} . " is not in the BGM table\n" if(!$track->{'Used'});
}

my $most = 0;

foreach my $line (@lines)
{
	if($line->{'Cheat'})
	{
		$line->{'Glyphs'} = ink_centered(layout($line->{'Text'}, $cheat_baseline, $cheat_left, $cheat_right), $cheat_left, $cheat_right);
	}
	elsif(exists($board_centre{$line->{'Place'}}) || $line->{'Place'} eq "match")
	{
		die "Subtitle build failed: \"" . $line->{'Text'} . "\" needs one row above the playfield\n" if(scalar(map { wrap($_) } split(/\\n/, $line->{'Text'})) > 1);

		my $half = (row_width($line->{'Text'}) + 1) / 2;
		my $centre = min(max($board_centre{$line->{'Place'}} // 160, $safe_left + $half), $safe_right - $half);

		$line->{'Glyphs'} = layout($line->{'Text'}, $match_baseline, $centre - 160, $centre + 160);
		$line->{'Fixed'} = 1;
	}
	else
	{
		$line->{'Glyphs'} = layout($line->{'Text'}, $baseline - ($line->{'Place'} eq "map" ? $map_lift : 0), 0, 320);
	}

	$most = scalar(@{$line->{'Glyphs'}}) if(scalar(@{$line->{'Glyphs'}}) > $most);
}

my $header_size = 0xDC;
my $names_data = join("", map { pack("a12 N", $_->[0], $_->[1]) } @names);
my $lines_data = "";
my @line_offsets;
my $glyph_table_size = 16 * scalar(@glyphs);
my $plut_data = pack("n32", 0x0000, $outline, $fill, (0x0000) x 29);
my $ccb_template = pack("N17", 0x3FE60000, 0, 0, 0, 0, 0, 0x00100000, 0, 0, 0x00010000, 0, 0, 0x1F001F00, 0, 0, 0, 0);

my $offset_names = $header_size;
my $offset_lines = align($offset_names + length($names_data));
my $offset_records = $offset_lines + 4 * scalar(@lines);
my $records = "";
my $save_words = 0;

foreach my $line (@lines)
{
	my @placed = @{$line->{'Glyphs'}};
	my ($left, $top) = (min(map { $_->[0] } @placed), min(map { $_->[1] } @placed) & ~1);
	my $columns = max(map { $_->[0] + $glyphs[$_->[2]]->{'W'} } @placed) - $left;
	my $rows = (max(map { $_->[1] + $glyphs[$_->[2]]->{'H'} } @placed) - $top + 1) >> 1;

	die "Subtitle build failed: \"" . $line->{'Text'} . "\" cannot be raised " . max(@raise) . " rows\n" if($top < max(@raise) && !$line->{'Cheat'} && !$line->{'Fixed'});

	$save_words = $columns * $rows if($columns * $rows > $save_words && !$line->{'Cheat'});
	push(@line_offsets, $offset_records + length($records));
	$records .= pack("N6 N*", $line->{'Frames'}, scalar(@placed), $left, $columns, $top | ($line->{'Fixed'} ? 0x8000 : 0), $rows, map { $_->[0] | ($_->[1] << 9) | ($_->[2] << 17) } @placed);
}

my $offset_glyphs = align($offset_records + length($records));
my $offset_glyph_data = $offset_glyphs + $glyph_table_size;
my $glyph_data = "";
my $glyph_table = "";

foreach my $glyph (@glyphs)
{
	$glyph_table .= pack("N N N N", $offset_glyph_data + length($glyph_data), $glyph->{'PRE0'}, $glyph->{'PRE1'}, 0);
	$glyph_data .= $glyph->{'Data'};
}

my $offset_ccbs = align($offset_glyph_data + length($glyph_data));
my $offset_plut = $offset_ccbs + 0x44 * $most;
my $offset_slots = $offset_plut + length($plut_data);
my $save_size = 24 + 8 * $save_words;
my $offset_bgm = $offset_slots + 256;
my $offset_cues = $offset_bgm + 4 * scalar(@bgm_index);
my $cue_data = "";

foreach my $track (@tracks)
{
	$track->{'Offset'} = $offset_cues + length($cue_data);
	$cue_data .= pack("N3", int(($_->{'Start'} + $bgm_latency) * 60 + 0.5), int(($_->{'End'} - $_->{'Start'}) * 60 + 0.5), $_->{'Line'}) foreach (@{$track->{'Cues'}});
	$cue_data .= pack("N3", 0xFFFFFFFF, 0, 0);
}

my $offset_lip_code = align($offset_cues + length($cue_data));
my $pose_data = "";

foreach my $pose (@{$poses})
{
	my ($member, $silent, $pattern) = (1 << $pose->{'Rest'}, 0, 0);

	$member |= 1 << $_ foreach (@{$pose->{'Silent'}}, @{$pose->{'Voiced'}});
	$silent |= 1 << $_ foreach (@{$pose->{'Silent'}});
	$pattern |= $pose->{'Voiced'}->[$_ % scalar(@{$pose->{'Voiced'}})] << (4 * $_) foreach (0 .. 7);
	$pose_data .= pack("a8 N3", $pose->{'Name'}, 1 << $speakers->{$pose->{'Who'}}, $pose->{'Rest'} | ($silent << 8) | ($member << 16) | ($pose->{'Frames'} << 24), $pattern);
}

$pose_data .= pack("N", 0);

my $offset_lip_poses = align($offset_lip_code + length($lip_code));
my $offset_lip_tracks = $offset_lip_poses + length($pose_data);
my $offset_lip_events = $offset_lip_tracks + 4 * scalar(@lip_index);
my $event_data = "";
my (%event_offset, $voice_count);

foreach my $name (sort(keys(%{$voices})))
{
	my %edges;

	foreach my $voice (@{$voices->{$name}})
	{
		my $start = max(0, int($voice->{'Start'} * 59.94 + 0.5) - $lip_lead);
		my $end = max($start + 1, int($voice->{'End'} * 59.94 + 0.5) - $lip_lead);

		$edges{$_} = 1 foreach ($start, $end);
		$voice->{'Fields'} = [$start, $end];
		$voice_count ++;
	}

	$event_offset{$name} = $offset_lip_events + length($event_data);

	my $previous = 0;

	foreach my $time (sort { $a <=> $b } keys(%edges))
	{
		my $mask = 0;

		$mask |= 1 << $speakers->{$_->{'Who'}} foreach (grep { $_->{'Fields'}->[0] <= $time && $time < $_->{'Fields'}->[1] } @{$voices->{$name}});

		next if($mask == $previous);

		die "Subtitle build failed: mouth sync track " . $name . " is too long\n" if($time >= 0xFFFF);

		$event_data .= pack("N", ($time << 16) | $mask);
		$previous = $mask;
	}

	$event_data .= pack("N", 0xFFFFFFFF);
}

my $offset_save = align($offset_lip_events + length($event_data));
my $blob = pack("l N34", -1, 0, 0, $offset_names, $offset_lines, $offset_glyphs, $offset_ccbs, $offset_plut, $offset_slots, scalar(@names), $offset_save, $offset_save + $save_size, 4 * $save_words, 0, 0, 0, 0xFFFFFFFF, 0, $offset_bgm, 0, 0, 0, 0, @raise, $cheat_first, 0, 0, 0);

$blob .= pack("N20", length($lip_code) ? $offset_lip_code : 0, $offset_lip_tracks, $offset_lip_poses, (0) x 14, $call_line, 0, 0);

$blob .= $names_data;
$blob .= "\x00" x ($offset_lines - length($blob));
$blob .= pack("N*", @line_offsets) . $records;
$blob .= "\x00" x ($offset_glyphs - length($blob));
$blob .= $glyph_table . $glyph_data;
$blob .= "\x00" x ($offset_ccbs - length($blob));
$blob .= $ccb_template x $most;
$blob .= $plut_data;
$blob .= "\xFF" x 256;
$blob .= pack("N*", map { ref($_) ? $_->{'Offset'} : 0 } @bgm_index);
$blob .= $cue_data;
$blob .= "\x00" x ($offset_lip_code - length($blob));
$blob .= $lip_code;
$blob .= "\x00" x ($offset_lip_poses - length($blob));
$blob .= $pose_data;
$blob .= pack("N*", map { $_ ? $event_offset{$_} : 0 } @lip_index);
$blob .= $event_data;
$blob .= "\x00" x ($offset_save - length($blob));
$blob .= "\x00" x (2 * $save_size);

my $template = subf_read(read_file_raw($original . "/SINArt/STORY.grf"))->[0];

write_file_raw($output, subf_build([{ 'NameField' => pack("a16", "Subtitles"), 'Extra' => $template->{'Extra'}, 'Data' => $blob }]));
unlink($replaced);

printf("-> %d clips, %d BGM tracks, %d cues, %d lines, %d glyphs, %d save words, %d mouth poses, %d voiced stretches, %d bytes\n", scalar(@names), scalar(@tracks), $cue_count, scalar(@lines), scalar(@glyphs), $save_words, scalar(@{$poses}), $voice_count // 0, -s $output);
print "\nSubtitles complete!\n";

sub align
{
	return ($_[0] + 3) & ~3;
}

sub hold_frames
{
	my ($text, $seconds, $hold) = @_;

	return int($hold * 60 + 0.5) if(defined($hold));

	my $letters = () = $text =~ /\S/g;
	my $frames = int($seconds * 60 + 0.5) + 24;
	my $reading = int($letters * 60 / 15 + 0.5);

	$frames = $reading if($reading > $frames);
	$frames = 72 if($frames < 72);

	return $frames;
}

sub layout
{
	my ($text, $bottom, $left_edge, $right_edge) = (@_, $baseline, 0, 320)[0 .. 3];

	my @rows = map { wrap($_) } split(/\\n/, $text);

	die "Subtitle build failed: \"" . $text . "\" needs " . scalar(@rows) . " rows\n" if(scalar(@rows) > 2);

	my @placed;
	my $y = $bottom - $pitch * (scalar(@rows) - 1);

	foreach my $row (@rows)
	{
		my $width = row_width($row);
		my $x = int(($left_edge + $right_edge - $width) / 2);

		foreach my $code (map { ord } split(//, $row))
		{
			my $source = $font->{$code} or die "Subtitle build failed: no glyph for \"" . chr($code) . "\" in \"" . $text . "\"\n";

			if($source->{'w'} && $source->{'h'})
			{
				my $left = $x + $source->{'x'} - 1;
				my $top = $y - $source->{'y'} - $source->{'h'} - 1;

				die "Subtitle build failed: \"" . $text . "\" leaves the screen\n" if($left < 0 || $left + $source->{'w'} + 2 > 320 || $top < 0 || $top + $source->{'h'} + 2 > 240);

				push(@placed, [$left, $top, glyph($code)]);
			}

			$x += $source->{'dw'};
		}

		$y += $pitch;
	}

	die "Subtitle build failed: \"" . $text . "\" has no visible glyphs\n" if(!@placed);

	return \@placed;
}

sub ink_centered
{
	my ($placed, $left_edge, $right_edge) = @_;

	my $ink_left = min(map { $_->[0] + 1 } @{$placed});
	my $ink_right = max(map { $_->[0] + $glyphs[$_->[2]]->{'W'} - 2 } @{$placed});
	my $shift = int(($left_edge + $right_edge - 1 - $ink_left - $ink_right) / 2);

	$_->[0] += $shift foreach (@{$placed});

	return $placed;
}

sub wrap
{
	my $row = $_[0];

	return ($row) if(row_width($row) <= $max_width);

	my @words = split(/ /, $row);
	my ($best, $score);

	for(my $i = 1; $i < scalar(@words); $i ++)
	{
		my ($first, $second) = (join(" ", @words[0 .. $i - 1]), join(" ", @words[$i .. $#words]));
		my ($a, $b) = (row_width($first), row_width($second));

		next if($a > $max_width || $b > $max_width);

		my $balance = abs($a - $b);

		($best, $score) = ([$first, $second], $balance) if(!defined($score) || $balance < $score);
	}

	die "Subtitle build failed: \"" . $row . "\" does not fit on two rows\n" if(!$best);

	return @{$best};
}

sub row_width
{
	my $width = 0;

	$width += ($font->{$_} or die "Subtitle build failed: no glyph for \"" . chr($_) . "\"\n")->{'dw'} foreach (map { ord } split(//, $_[0]));

	return $width - 1;
}

sub glyph
{
	my $code = $_[0];

	return $glyph_index{$code} if(exists($glyph_index{$code}));

	my $source = $font->{$code};
	my ($width, $height) = ($source->{'w'} + 2, $source->{'h'} + 2);
	my @cells = map { [(0) x $width] } (1 .. $height);

	for(my $y = 0; $y < $source->{'h'}; $y ++)
	{
		for(my $x = 0; $x < $source->{'w'}; $x ++)
		{
			next if(substr($source->{'rows'}->[$y], $x, 1) ne "1");

			for(my $dy = 0; $dy <= 2; $dy ++)
			{
				for(my $dx = 0; $dx <= 2; $dx ++)
				{
					$cells[$y + $dy]->[$x + $dx] ||= 1;
				}
			}
		}
	}

	for(my $y = 0; $y < $source->{'h'}; $y ++)
	{
		for(my $x = 0; $x < $source->{'w'}; $x ++)
		{
			$cells[$y + 1]->[$x + 1] = 2 if(substr($source->{'rows'}->[$y], $x, 1) eq "1");
		}
	}

	my $words = int(($width * 2 + 31) / 32);

	$words = 2 if($words < 2);

	my $data = join("", map { pack("B*", join("", map { sprintf("%02b", $_) } @{$_}) . ("0" x ($words * 32 - 2 * $width))) } @cells);

	push(@glyphs, { 'Data' => $data, 'W' => $width, 'H' => $height, 'PRE0' => (($height - 1) << 6) | 2, 'PRE1' => (($words - 2) << 24) | ($width - 1) });
	$glyph_index{$code} = $#glyphs;

	return $#glyphs;
}

sub font_read
{
	my $file = $_[0];

	open(my $handle, '<', $file) or die "Subtitle build failed: cannot read " . $file . ": $!\n";

	my (%glyphs, $glyph, $bitmap);

	while(my $line = <$handle>)
	{
		$line =~ s/\r?\n$//;

		if($line =~ /^ENCODING (-?\d+)/)
		{
			$glyph = { 'code' => $1, 'rows' => [] };
		}
		elsif($line =~ /^DWIDTH (-?\d+)/)
		{
			$glyph->{'dw'} = $1;
		}
		elsif($line =~ /^BBX (-?\d+) (-?\d+) (-?\d+) (-?\d+)/)
		{
			@{$glyph}{qw(w h x y)} = ($1, $2, $3, $4);
		}
		elsif($line =~ /^BITMAP/)
		{
			$bitmap = 1;
		}
		elsif($line =~ /^ENDCHAR/)
		{
			$bitmap = 0;
			$glyphs{$glyph->{'code'}} = $glyph if($glyph->{'code'} >= 32);
		}
		elsif($bitmap)
		{
			push(@{$glyph->{'rows'}}, substr(unpack("B*", pack("H*", $line)), 0, $glyph->{'w'}));
		}
	}

	close($handle);

	return \%glyphs;
}

sub clip_lengths
{
	my $folder = $_[0];

	my %lengths;

	foreach my $bank (glob($folder . "/*.AIFC"))
	{
		foreach my $member (@{subf_read(read_file_raw($bank))})
		{
			(my $clip = $member->{'Name'}) =~ s/\.aifc$//i;
			my $data = $member->{'Data'};
			my $comm = index($data, "COMM");

			next if($comm < 0);

			my ($frames, $exponent, $mantissa) = unpack("x10 N x2 n N", substr($data, $comm, 26));
			my $rate = $mantissa * 2 ** (($exponent & 0x7FFF) - 16383 - 31);

			$lengths{$clip} = $frames / $rate if($rate);
		}
	}

	return \%lengths;
}

sub bgm_read
{
	my $file = $_[0];

	open(my $handle, '<:encoding(UTF-8)', $file) or die "Subtitle build failed: cannot read " . $file . ": $!\n";

	my (@tracks, $cue);

	while(my $line = <$handle>)
	{
		$line =~ s/\r?\n$//;

		if($line =~ /^\@TRACK (\S+)/)
		{
			push(@tracks, { 'Name' => $1, 'Cues' => [] });
		}
		elsif($line =~ /^\@CUE ([\d.]+) ([\d.]+)/ && @tracks)
		{
			$cue = { 'Start' => $1, 'End' => $2 };
		}
		elsif($line =~ /^(JP|EN|NOTE)\t(.*)/ && $cue)
		{
			$cue->{$1} = $2;
		}
		elsif($line eq "\@END" && $cue)
		{
			push(@{$tracks[-1]->{'Cues'}}, $cue);
			undef($cue);
		}
	}

	close($handle);

	return grep { @{$_->{'Cues'}} } @tracks;
}

sub lip_read
{
	my $file = $_[0];

	open(my $handle, '<', $file) or die "Subtitle build failed: cannot read " . $file . ": $!\n";

	my (@poses, %voices, %speakers, $track);

	while(my $line = <$handle>)
	{
		$line =~ s/\r?\n$//;

		if($line =~ /^\@POSE (\S+) (\S+) (\d+) (\d) ([\d,]+) ([\d,]+)$/)
		{
			my $pose = { 'Name' => $1, 'Who' => $2, 'Frames' => $3, 'Rest' => $4, 'Silent' => [split(/,/, $5)], 'Voiced' => [split(/,/, $6)] };

			die "Subtitle build failed: mouth pose " . $pose->{'Name'} . " uses a frame it does not have\n" if(grep { $_ > 7 || $_ >= $pose->{'Frames'} } $pose->{'Rest'}, @{$pose->{'Silent'}}, @{$pose->{'Voiced'}});
			die "Subtitle build failed: mouth pose " . $pose->{'Name'} . " needs a voiced pattern of 1, 2, 4 or 8 frames\n" if(8 % scalar(@{$pose->{'Voiced'}}));
			die "Subtitle build failed: mouth pose " . $pose->{'Name'} . " is listed twice\n" if(grep { substr($_->{'Name'}, 0, 8) eq substr($pose->{'Name'}, 0, 8) && $_->{'Frames'} == $pose->{'Frames'} } @poses);

			$speakers{$pose->{'Who'}} //= scalar(keys(%speakers));
			push(@poses, $pose);
		}
		elsif($line =~ /^\@TRACK (\S+)/)
		{
			$track = $1;
		}
		elsif($line =~ /^\@VOICE ([\d.]+) ([\d.]+) (\S+)$/ && defined($track))
		{
			my $voice = { 'Start' => $1, 'End' => $2, 'Who' => $3 };

			die "Subtitle build failed: mouth sync voice at " . $voice->{'Start'} . " in " . $track . " ends before it starts\n" if($voice->{'End'} <= $voice->{'Start'});

			$speakers{$voice->{'Who'}} //= scalar(keys(%speakers));
			push(@{$voices{$track}}, $voice);
		}
		elsif($line =~ /^\@/)
		{
			die "Subtitle build failed: bad mouth sync line: " . $line . "\n";
		}
	}

	close($handle);

	die "Subtitle build failed: more than 16 mouth sync characters\n" if(scalar(keys(%speakers)) > 16);

	return (\@poses, \%voices, \%speakers);
}

sub script_read
{
	my $file = $_[0];

	open(my $handle, '<:encoding(UTF-8)', $file) or die "Subtitle build failed: cannot read " . $file . ": $!\n";

	my (@blocks, $block);

	while(my $line = <$handle>)
	{
		$line =~ s/\r?\n$//;

		if($line =~ /^\@BLOCK (.*)/)
		{
			$block = { map { split(/=/, $_, 2) } split(/ /, $1) };
		}
		elsif($line =~ /^(JP|EN|NOTE)\t(.*)/ && $block)
		{
			$block->{$1} = $2;
		}
		elsif($line eq "\@END" && $block)
		{
			$block->{'EN'} //= "";
			push(@blocks, $block);
			undef($block);
		}
	}

	close($handle);

	return @blocks;
}
