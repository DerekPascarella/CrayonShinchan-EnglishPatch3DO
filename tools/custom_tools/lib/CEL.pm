package CEL;

use strict;
use Exporter 'import';
use File::Basename qw(dirname);
use File::Spec;
use Imager;
use SUBF qw(read_file_raw write_file_raw);

our @EXPORT = qw(chunks_read chunks_build cel_frames cel_info cel_format cel_decode cel_rows cel_image cel_replace cel_create imag_info imag_image imag_replace image_read image_rows rows_image);

my $three_it = File::Spec->catfile(dirname(File::Spec->rel2abs(__FILE__)), "..", "..", "tools", $^O eq "MSWin32" ? "3it.exe" : "3it");
my @depths = (0, 1, 2, 4, 6, 8, 16, 0);
my $clear = "\x00\x00\x00\x00";
my @bit_values;
my @wide15;

sub chunks_read
{
	my $data = $_[0];

	my @chunks;

	for(my $position = 0; $position < length($data); )
	{
		my ($id, $size) = unpack("a4 N", substr($data, $position, 8));

		die "chunks_read() found chunk " . $id . " of " . $size . " bytes at " . $position . " in " . length($data) . " bytes" if($position + 8 > length($data) || $size < 8 || $position + $size > length($data));

		push(@chunks, { 'ID' => $id, 'Body' => substr($data, $position + 8, $size - 8) });
		$position += $size;
	}

	return \@chunks;
}

sub chunks_build
{
	return join("", map { pack("a4 N", $_->{'ID'}, 8 + length($_->{'Body'})) . $_->{'Body'} } @{$_[0]});
}

sub cel_frames
{
	my $chunks = $_[0];

	my ($ccb, $plut, @frames, @waiting);

	foreach my $chunk (@{$chunks})
	{
		if($chunk->{'ID'} eq "CCB ")
		{
			$ccb = $chunk;
		}
		elsif($chunk->{'ID'} eq "PLUT")
		{
			$plut = $chunk;
			$_->{'PLUT'} = $chunk foreach (@waiting);
			@waiting = ();
		}
		elsif($chunk->{'ID'} eq "PDAT")
		{
			die "cel_frames() found a PDAT chunk before any CCB chunk" if(!$ccb);

			push(@frames, { 'CCB' => $ccb, 'PLUT' => $plut, 'PDAT' => $chunk });
			push(@waiting, $frames[-1]) if(!$plut);
		}
	}

	return \@frames;
}

sub cel_info
{
	my $frame = $_[0];

	die "cel_info() found a CCB chunk of " . length($frame->{'CCB'}->{'Body'}) . " bytes" if(length($frame->{'CCB'}->{'Body'}) < 72);

	my ($flags, $pixc, $pre0, $pre1) = unpack("x4 N x44 N N N", $frame->{'CCB'}->{'Body'});
	my $packed = ($flags & 0x200) ? 1 : 0;
	my $preamble = 0;

	if(!($flags & 0x400000))
	{
		$preamble = $packed ? 4 : 8;

		die "cel_info() found a PDAT chunk too short for its preamble" if(length($frame->{'PDAT'}->{'Body'}) < $preamble);

		$pre0 = unpack("N", $frame->{'PDAT'}->{'Body'});
		$pre1 = unpack("x4 N", $frame->{'PDAT'}->{'Body'}) if(!$packed);
	}

	my $bpp = $depths[$pre0 & 7];
	my $coded = ($pre0 & 0x10) ? 0 : 1;

	die "cel_info() found depth code " . ($pre0 & 7) if(!$bpp);
	die "cel_info() found PLUTA bits in a " . $bpp . " bpp coded cel, which this module does not handle" if($coded && $bpp < 6 && ($flags & 0xE));

	my %info = ('Flags' => $flags, 'PIXC' => $pixc, 'PRE0' => $pre0, 'PRE1' => $pre1, 'Preamble' => $preamble, 'BPP' => $bpp, 'Coded' => $coded, 'Packed' => $packed, 'Width' => ($pre1 & 0x7FF) + 1, 'Height' => (($pre0 >> 6) & 0x3FF) + 1, 'BGND' => ($flags & 0x20) ? 1 : 0);

	$info{'Stride'} = (($bpp >= 8 ? ($pre1 >> 16) & 0x3FF : $pre1 >> 24) + 2) * 4 if(!$packed);
	$info{'PBit'} = $bpp == 16 ? 0x8000 : $bpp == 6 ? 0x20 : 0;

	if($coded)
	{
		die "cel_info() found a coded cel without a PLUT chunk" if(!$frame->{'PLUT'});

		my $count = unpack("N", $frame->{'PLUT'}->{'Body'});
		my $limit = $bpp < 6 ? 1 << $bpp : 32;

		die "cel_info() found a PLUT chunk of " . length($frame->{'PLUT'}->{'Body'}) . " bytes for " . $count . " entries" if(4 + 2 * $count > length($frame->{'PLUT'}->{'Body'}));

		$count = $limit if($count > $limit);
		$info{'PLUT'} = [unpack("x4 n" . $count, $frame->{'PLUT'}->{'Body'})];
	}

	return \%info;
}

sub cel_decode
{
	my ($info, $pdat) = @_;

	my $bpp = $info->{'BPP'};
	my $width = $info->{'Width'};
	my $length = length($pdat);
	my $position = $info->{'Preamble'};
	my $lookup = $bit_values[$bpp] //= { map { sprintf("%0" . $bpp . "b", $_) => $_ } (0 .. ($bpp < 8 ? (1 << $bpp) - 1 : 0)) };
	my $counts = $bit_values[6] //= { map { sprintf("%06b", $_) => $_ } (0 .. 63) };
	my @rows;

	for(my $y = 0; $y < $info->{'Height'}; $y ++)
	{
		my @row;

		if(!$info->{'Packed'})
		{
			my $stride = $info->{'Stride'};

			die "cel_decode() found rows of " . $stride . " bytes for " . $width . " pixels of " . $bpp . " bits" if($stride * 8 < $width * $bpp);
			die "cel_decode() found row " . $y . " past the end of the PDAT" if($position + $stride > $length);

			@row = $bpp == 16 ? unpack("n" . $width, substr($pdat, $position, $stride)) : $bpp == 8 ? unpack("C" . $width, substr($pdat, $position, $stride)) : @{$lookup}{unpack("(a" . $bpp . ")" . $width, unpack("B*", substr($pdat, $position, $stride)))};
			$position += $stride;
		}
		elsif($bpp >= 8)
		{
			die "cel_decode() found row " . $y . " past the end of the PDAT" if($position + 2 > $length);

			my $bytes = $bpp >> 3;
			my $format = $bpp == 16 ? "n" : "C";
			my $end = $position + ((unpack("n", substr($pdat, $position, 2)) & 0x3FF) + 2) * 4;

			die "cel_decode() found row " . $y . " past the end of the PDAT" if($end > $length);

			for(my $at = $position + 2; $at < $end && scalar(@row) < $width; )
			{
				my $head = ord(substr($pdat, $at, 1));
				my $count = ($head & 0x3F) + 1;

				last if($head < 0x40);

				$at ++;

				if($head < 0x80)
				{
					die "cel_decode() found a literal packet past the end of row " . $y if($at + $count * $bytes > $end);

					push(@row, unpack($format . $count, substr($pdat, $at, $count * $bytes)));
					$at += $count * $bytes;
				}
				elsif($head < 0xC0)
				{
					push(@row, (undef) x $count);
				}
				else
				{
					die "cel_decode() found a repeat packet past the end of row " . $y if($at + $bytes > $end);

					push(@row, (unpack($format, substr($pdat, $at, $bytes))) x $count);
					$at += $bytes;
				}
			}

			$position = $end;
		}
		else
		{
			die "cel_decode() found row " . $y . " past the end of the PDAT" if($position + 1 > $length);

			my $size = (ord(substr($pdat, $position, 1)) + 2) * 4;

			die "cel_decode() found row " . $y . " past the end of the PDAT" if($position + $size > $length);

			my $bits = unpack("B*", substr($pdat, $position, $size));
			my $limit = $size * 8;

			for(my $bit = 8; $bit + 8 <= $limit && scalar(@row) < $width; )
			{
				my $type = substr($bits, $bit, 2);
				my $count = $counts->{substr($bits, $bit + 2, 6)} + 1;

				last if($type eq "00");

				$bit += 8;

				if($type eq "01")
				{
					die "cel_decode() found a literal packet past the end of row " . $y if($bit + $count * $bpp > $limit);

					push(@row, @{$lookup}{unpack("(a" . $bpp . ")" . $count, substr($bits, $bit, $count * $bpp))});
					$bit += $count * $bpp;
				}
				elsif($type eq "10")
				{
					push(@row, (undef) x $count);
				}
				else
				{
					die "cel_decode() found a repeat packet past the end of row " . $y if($bit + $bpp > $limit);

					push(@row, ($lookup->{substr($bits, $bit, $bpp)}) x $count);
					$bit += $bpp;
				}
			}

			$position += $size;
		}

		die "cel_decode() found " . scalar(@row) . " pixels in row " . $y . ", the cel is " . $width . " wide" if(scalar(@row) > $width);

		$#row = $width - 1;
		push(@rows, \@row);
	}

	return { 'Rows' => \@rows, 'Used' => $position };
}

sub cel_rows
{
	my ($info, $values) = @_;

	my $bpp = $info->{'BPP'};
	my $zero = $info->{'BGND'} ? "\x00\x00\x00\xFF" : $clear;
	my @table;
	my @rows;

	if($info->{'Coded'} && $bpp == 8)
	{
		@table = @{coded8_table($info)};
	}
	elsif($info->{'Coded'})
	{
		my @colors = map { ($_ & 0x7FFF) ? wide15($_ & 0x7FFF) : $zero } @{$info->{'PLUT'}};

		@table = $bpp == 6 ? (@colors, (undef) x (32 - scalar(@colors)), @colors) : @colors;
	}
	elsif($bpp == 8)
	{
		@table = map { pack("C4", int((($_ >> 5) & 7) * 255 / 7 + 0.5), int((($_ >> 2) & 7) * 255 / 7 + 0.5), ($_ & 3) * 85, 255) } (0 .. 255);
		$table[0] = $zero;
	}

	for(my $y = 0; $y < scalar(@{$values}); $y ++)
	{
		my $row = "";

		if(!$info->{'Coded'} && $bpp == 16)
		{
			$row = join("", map { !defined($_) ? $clear : ($_ & 0x7FFF) ? ($wide15[$_ & 0x7FFF] //= wide15($_ & 0x7FFF)) : $zero } @{$values->[$y]});
		}
		else
		{
			my $mask = $info->{'Coded'} && $bpp == 16 ? 0x1F : 0xFFFF;

			foreach my $value (@{$values->[$y]})
			{
				my $pixel = defined($value) ? $table[$value & $mask] : $clear;

				die "cel_rows() found pixel value " . $value . " in row " . $y . ", the PLUT has " . scalar(@{$info->{'PLUT'}}) . " entries" if(!defined($pixel));

				$row .= $pixel;
			}
		}

		push(@rows, $row);
	}

	return \@rows;
}

sub coded8_table
{
	my $info = $_[0];

	my $zero = $info->{'BGND'} ? "\x00\x00\x00\xFF" : $clear;
	my @shifts = (4, 1, 2, 3);
	my @table;

	for(my $value = 0; $value < 256; $value ++)
	{
		my $entry = $info->{'PLUT'}->[$value & 0x1F];

		if(!defined($entry))
		{
			push(@table, undef);
			next;
		}

		if(!($entry & 0x7FFF))
		{
			push(@table, $zero);
			next;
		}

		my $control = ($entry & 0x8000) ? $info->{'PIXC'} >> 16 : $info->{'PIXC'} & 0xFFFF;
		my $source = ($control >> 13) & 3;
		my $factor = ($source == 1 ? $value >> 5 : ($control >> 10) & 7) + 1;
		my $shift = $shifts[($control >> 8) & 3];
		my @channels = map { my $c = ($_ * $factor) >> $shift; $c > 31 ? 31 : $c } (($entry >> 10) & 31, ($entry >> 5) & 31, $entry & 31);

		push(@table, pack("C4", (map { ($_ << 3) | ($_ >> 2) } @channels), 255));
	}

	return \@table;
}

sub coded8_values
{
	my ($info, $rows, $old_rows, $name, $caller) = @_;

	my $table = coded8_table($info);
	my %reverse;
	my @values;

	for(my $value = 255; $value >= 1; $value --)
	{
		$reverse{$table->[$value]} = $value if(defined($table->[$value]) && $table->[$value] ne $clear);
	}

	for(my $y = 0; $y < scalar(@{$rows}); $y ++)
	{
		my @pixels = unpack("(a4)*", $rows->[$y]);
		my @row;

		for(my $x = 0; $x < scalar(@pixels); $x ++)
		{
			my $pixel = $pixels[$x];
			my $was = $old_rows ? $old_rows->[$y]->[$x] : undef;

			if($pixel eq $clear && $info->{'Packed'})
			{
				push(@row, undef);
			}
			elsif($pixel eq $clear)
			{
				my ($blank) = defined($was) && defined($table->[$was]) && $table->[$was] eq $clear ? ($was) : grep { defined($table->[$_]) && $table->[$_] eq $clear } (0 .. 255);

				die $caller . " found a transparent pixel at (" . $x . ", " . $y . ") in " . $name . ", which this unpacked cel cannot hold" if(!defined($blank));

				push(@row, $blank);
			}
			elsif(defined($was) && defined($table->[$was]) && $table->[$was] eq $pixel)
			{
				push(@row, $was);
			}
			elsif(defined($reverse{$pixel}))
			{
				push(@row, $reverse{$pixel});
			}
			else
			{
				die $caller . " found color #" . unpack("H6", $pixel) . " at (" . $x . ", " . $y . ") in " . $name . ", which no PLUT entry and multiplier of this cel can show";
			}
		}

		push(@values, \@row);
	}

	return \@values;
}

sub rows_unpacked
{
	my ($info, $values) = @_;

	my $bpp = $info->{'BPP'};
	my $data = "";

	foreach my $row (@{$values})
	{
		my $bits = $bpp == 8 ? pack("C*", map { $_ // 0 } @{$row}) : pack("B*", join("", map { sprintf("%0" . $bpp . "b", $_ // 0) } @{$row}));

		$data .= $bits . ("\x00" x ($info->{'Stride'} - length($bits)));
	}

	return $data;
}

sub wide15
{
	my $color = $_[0];

	return pack("C4", (map { ($_ << 3) | ($_ >> 2) } (($color >> 10) & 31, ($color >> 5) & 31, $color & 31)), 255);
}

sub cel_image
{
	my ($data, $index) = @_;

	my $frame = cel_frames(chunks_read($data))->[$index // 0] or die "cel_image() found no frame " . ($index // 0);
	my $info = cel_info($frame);

	return rows_image(cel_rows($info, cel_decode($info, $frame->{'PDAT'}->{'Body'})->{'Rows'}), $info->{'Width'});
}

sub image_read
{
	my $source = $_[0];

	my $image = ref($source) ? $source : Imager->new(file => $source) or die "image_read() failed to read " . $source . ": " . Imager->errstr;

	$image = $image->to_rgb8() if($image->type() ne "direct" || $image->bits() ne "8");
	$image = $image->convert(matrix => [[1, 0], [1, 0], [1, 0], [0, 1]]) if($image->getchannels() == 2);
	$image = $image->convert(preset => "rgb") if($image->getchannels() == 1);
	$image = $image->convert(preset => "addalpha") if($image->getchannels() == 3);

	return $image;
}

sub image_rows
{
	my $image = $_[0];

	my @rows;

	for(my $y = 0; $y < $image->getheight(); $y ++)
	{
		my $row = $image->getsamples(y => $y, channels => [0, 1, 2, 3]);

		$row = join("", map { substr($_, 3) eq "\x00" ? $clear : $_ } unpack("(a4)*", $row)) if($row =~ /\x00/);
		push(@rows, $row);
	}

	return \@rows;
}

sub rows_image
{
	my ($rows, $width) = @_;

	my $image = Imager->new(xsize => $width, ysize => scalar(@{$rows}), channels => 4) or die "rows_image() failed: " . Imager->errstr;

	for(my $y = 0; $y < scalar(@{$rows}); $y ++)
	{
		$image->setscanline(y => $y, pixels => $rows->[$y], type => "8bit");
	}

	return $image;
}

sub image_check
{
	my ($info, $rows, $name, $kind) = @_;

	my $bpp = $info->{'BPP'};
	my %palette;
	my %verdict;

	return if($info->{'Coded'} && $bpp == 8);

	if($info->{'Coded'})
	{
		my $plut = $info->{'PLUT'};

		for(my $i = $#{$plut}; $i >= 0; $i --)
		{
			$palette{substr(wide15($plut->[$i] & 0x7FFF), 0, 3)} = $plut->[$i] & 0x7FFF;
		}
	}

	my $see_through = $info->{'Packed'} || !$info->{'BGND'} && (!$info->{'Coded'} || defined($palette{"\x00\x00\x00"}) && $palette{"\x00\x00\x00"} == 0);

	for(my $y = 0; $y < scalar(@{$rows}); $y ++)
	{
		my $x = 0;

		foreach my $pixel (unpack("(a4)*", $rows->[$y]))
		{
			my $problem = $verdict{$pixel};

			if(!defined($problem))
			{
				my ($red, $green, $blue, $alpha) = unpack("C4", $pixel);
				my $color = sprintf("#%02X%02X%02X", $red, $green, $blue);
				my $value;

				$problem = "";

				if($alpha == 0)
				{
					$problem = "a transparent pixel\t, which this " . $kind . " cannot hold" . ($kind ne "cel" ? "" : $info->{'BGND'} ? " (it is unpacked and has the BGND flag)" : " (it is unpacked and its PLUT has no black entry)") if(!$see_through);
				}
				elsif($alpha != 255)
				{
					$problem = "alpha " . $alpha . "\t, only 0 and 255 can be encoded";
				}
				elsif($info->{'Coded'})
				{
					$value = $palette{substr($pixel, 0, 3)};
					$problem = "color " . $color . "\t, which is not one of the " . scalar(@{$info->{'PLUT'}}) . " PLUT colors of the " . $kind if(!defined($value));
				}
				elsif($bpp == 16)
				{
					my @near = map { (($_ >> 3) << 3) | ($_ >> 5) } ($red, $green, $blue);

					$value = (($red >> 3) << 10) | (($green >> 3) << 5) | ($blue >> 3);
					$problem = "color " . $color . "\t, which is not a 15-bit color (it would be stored as " . sprintf("#%02X%02X%02X", @near) . ")" if($near[0] != $red || $near[1] != $green || $near[2] != $blue);
				}
				else
				{
					$value = (($red >> 5) << 5) | (($green >> 5) << 2) | ($blue >> 6);
					$problem = "color " . $color . "\t, which is not an 8 bpp color" if(int(($red >> 5) * 255 / 7 + 0.5) != $red || int(($green >> 5) * 255 / 7 + 0.5) != $green || ($blue >> 6) * 85 != $blue);
				}

				$problem = "opaque black\t, which is transparent on screen because the " . $kind . " has no BGND flag" if($problem eq "" && defined($value) && $value == 0 && !$info->{'BGND'});
				$verdict{$pixel} = $problem;
			}

			if($problem ne "")
			{
				my ($what, $why) = split(/\t/, $problem);

				die "found " . $what . " at (" . $x . ", " . $y . ") in " . $name . $why;
			}

			$x ++;
		}
	}
}

sub cel_replace
{
	my ($data, $png, $work, $index, $plut) = @_;

	$index //= 0;

	my $name = ref($png) ? "the given image" : $png;
	my $chunks = chunks_read($data);
	my $frame = cel_frames($chunks)->[$index] or die "cel_replace() found no frame " . $index . " to replace with " . $name;
	my $info = cel_info($frame);

	if($plut)
	{
		my @entries = @{$info->{'PLUT'} // []};

		die "cel_replace() was given PLUT entries for " . $name . ", but its cel is not coded" if(!$info->{'Coded'});
		die "cel_replace() was given PLUT entries for " . $name . ", but its cel has " . scalar(@{cel_frames($chunks)}) . " frames sharing the PLUT" if(scalar(@{cel_frames($chunks)}) != 1);

		foreach my $slot (sort { $a <=> $b } keys %{$plut})
		{
			die "cel_replace() was given PLUT entry " . $slot . " for " . $name . ", the PLUT has " . scalar(@entries) . " entries" if($slot > $#entries);

			$entries[$slot] = $plut->{$slot} & 0x7FFF;
		}

		$frame->{'PLUT'}->{'Body'} = pack("N n*", scalar(@entries), @entries) . (scalar(@entries) % 2 ? "\x00\x00" : "");
		$info = cel_info($frame);
	}

	my $body = $frame->{'PDAT'}->{'Body'};
	my $old = cel_decode($info, $body);

	die "cel_replace() found " . (length($body) - $old->{'Used'}) . " bytes after the pixel rows of the cel that " . $name . " replaces" if($old->{'Used'} != length($body));

	my $image = image_read($png);

	die "cel_replace() found " . $name . " is " . $image->getwidth() . "x" . $image->getheight() . ", the cel is " . $info->{'Width'} . "x" . $info->{'Height'} if($image->getwidth() != $info->{'Width'} || $image->getheight() != $info->{'Height'});

	my $rows = image_rows($image);
	my $before = cel_rows($info, $old->{'Rows'});

	return $data if(join("", @{$rows}) eq join("", @{$before}));

	eval { image_check($info, $rows, $name, "cel"); 1 } or die "cel_replace() " . $@;

	frame_store($frame, $info, $rows, $old->{'Rows'}, $work, $name, "cel_replace()");

	return chunks_build($chunks);
}

sub cel_create
{
	my ($template, $png, $work, %options) = @_;

	my $name = ref($png) ? "the given image" : $png;
	my $chunks = chunks_read($template);
	my $frames = cel_frames($chunks);

	die "cel_create() needs a template cel with one picture, it has " . scalar(@{$frames}) if(scalar(@{$frames}) != 1);

	my $frame = $frames->[0];
	my $info = cel_info($frame);
	my $image = image_read($png);
	my ($width, $height) = ($image->getwidth(), $image->getheight());

	die "cel_create() cannot make a cel of " . $width . "x" . $height . " from " . $name if($width > 2048 || $height > 1024);

	my $pre0 = ($info->{'PRE0'} & ~0xFFC0) | (($height - 1) << 6);
	my $pre1 = ($info->{'PRE1'} & ~0x7FF) | ($width - 1);

	if(!$info->{'Packed'})
	{
		my $words = int(($width * $info->{'BPP'} + 31) / 32);

		$words = 2 if($words < 2);
		$pre1 = $info->{'BPP'} >= 8 ? ($pre1 & ~0x3FF0000) | (($words - 2) << 16) : ($pre1 & 0xFFFFFF) | (($words - 2) << 24);
	}

	if($options{'PLUT'})
	{
		my @entries = map { $_ & 0x7FFF } @{$options{'PLUT'}};
		my $limit = $info->{'BPP'} < 6 ? 1 << $info->{'BPP'} : 32;

		die "cel_create() was given a PLUT for an uncoded template" if(!$info->{'Coded'});
		die "cel_create() was given " . scalar(@entries) . " PLUT entries, a " . $info->{'BPP'} . " bpp cel holds 1 to " . $limit if(!@entries || scalar(@entries) > $limit);

		$frame->{'PLUT'}->{'Body'} = pack("N n*", scalar(@entries), @entries) . (scalar(@entries) % 2 ? "\x00\x00" : "");
	}

	my $ccb = $frame->{'CCB'}->{'Body'};

	substr($ccb, 64, 8) = pack("N N", $width, $height);
	substr($ccb, 56, 8) = pack("N N", $pre0, $pre1) if(!$info->{'Preamble'});
	substr($ccb, 60, 4) = pack("N", $pre1) if($info->{'Preamble'} && $info->{'Packed'});
	substr($ccb, 20, 4) = pack("N", ($options{'X'} * 65536) & 0xFFFFFFFF) if(defined($options{'X'}));
	substr($ccb, 24, 4) = pack("N", ($options{'Y'} * 65536) & 0xFFFFFFFF) if(defined($options{'Y'}));
	$frame->{'CCB'}->{'Body'} = $ccb;
	$frame->{'PDAT'}->{'Body'} = !$info->{'Preamble'} ? "" : $info->{'Packed'} ? pack("N", $pre0) : pack("N N", $pre0, $pre1);
	$info = cel_info($frame);

	my $rows = image_rows($image);

	eval { image_check($info, $rows, $name, "cel"); 1 } or die "cel_create() " . $@;

	frame_store($frame, $info, $rows, undef, $work, $name, "cel_create()");

	return chunks_build($chunks);
}

sub cel_format
{
	my ($data, $index) = @_;

	my $frame = cel_frames(chunks_read($data))->[$index // 0] or die "cel_format() found no frame " . ($index // 0);

	return cel_info($frame);
}

sub frame_store
{
	my ($frame, $info, $rows, $old_rows, $work, $name, $caller) = @_;

	my $body = $frame->{'PDAT'}->{'Body'};
	my $native = $info->{'Coded'} && $info->{'BPP'} == 8;
	my $encoded = $native ? ($info->{'Packed'} ? rows_pack($info, coded8_values($info, $rows, $old_rows, $name, $caller)) : rows_unpacked($info, coded8_values($info, $rows, $old_rows, $name, $caller))) : rows_encode($info, $rows, $work, $name, $caller);
	my $marked = 0;

	if($info->{'PBit'} && $old_rows)
	{
		my $bit = $info->{'PBit'};
		my $values = cel_decode({ %{$info}, 'Preamble' => 0 }, $encoded)->{'Rows'};

		for(my $y = 0; $y < $info->{'Height'}; $y ++)
		{
			for(my $x = 0; $x < $info->{'Width'}; $x ++)
			{
				next if(!defined($values->[$y]->[$x]) || !defined($old_rows->[$y]->[$x]) || !($old_rows->[$y]->[$x] & $bit));

				$values->[$y]->[$x] |= $bit;
				$marked ++;
			}
		}

		if($marked)
		{
			die $caller . " cannot carry the P-mode bits of the unpacked cel that " . $name . " replaces" if(!$info->{'Packed'});

			$encoded = rows_pack($info, $values);
		}
	}

	$frame->{'PDAT'}->{'Body'} = substr($body, 0, $info->{'Preamble'}) . $encoded;

	my $new = cel_decode($info, $frame->{'PDAT'}->{'Body'});

	die $caller . " found the rebuilt rows of " . $name . " end at byte " . $new->{'Used'} . " of " . length($frame->{'PDAT'}->{'Body'}) if($new->{'Used'} != length($frame->{'PDAT'}->{'Body'}));

	my $after = cel_rows($info, $new->{'Rows'});

	rows_compare($rows, $after, $name, "the rebuilt cel", $caller);

	if($info->{'PBit'})
	{
		my $bit = $info->{'PBit'};

		for(my $y = 0; $y < $info->{'Height'}; $y ++)
		{
			for(my $x = 0; $x < $info->{'Width'}; $x ++)
			{
				my $value = $new->{'Rows'}->[$y]->[$x];
				my $was = $old_rows ? $old_rows->[$y]->[$x] : undef;

				next if(!defined($value));
				die $caller . " found a wrong P-mode bit at (" . $x . ", " . $y . ") in the cel rebuilt from " . $name if((($value & $bit) ? 1 : 0) != (defined($was) && ($was & $bit) ? 1 : 0));
			}
		}
	}

	if($marked)
	{
		my $check = $work . "/replace_check.cel";
		my $decoded = $work . "/replace_check.png";
		my $ccb = $frame->{'CCB'}->{'Body'};

		substr($ccb, 4, 4) = pack("N", $info->{'Flags'} | 0x400000);
		substr($ccb, 56, 8) = pack("N N", $info->{'PRE0'}, $info->{'PRE1'});
		unlink($decoded);
		write_file_raw($check, chunks_build([{ 'ID' => "CCB ", 'Body' => $ccb }, $frame->{'PLUT'} ? $frame->{'PLUT'} : (), { 'ID' => "PDAT", 'Body' => $encoded }]));
		run_three_it("to-png", $check, "-o", $decoded);
		rows_compare($rows, image_rows(image_read($decoded)), $name, "the 3it decode of the rebuilt cel", $caller);
		unlink($check, $decoded);
	}
}

sub rows_compare
{
	my ($wanted, $got, $name, $what, $caller) = @_;

	die $caller . " found " . scalar(@{$got}) . " rows in " . $what . ", " . $name . " has " . scalar(@{$wanted}) if(scalar(@{$got}) != scalar(@{$wanted}));

	for(my $y = 0; $y < scalar(@{$wanted}); $y ++)
	{
		next if($wanted->[$y] eq $got->[$y]);

		my @first = unpack("(a4)*", $wanted->[$y]);
		my @second = unpack("(a4)*", $got->[$y]);

		for(my $x = 0; $x < scalar(@first); $x ++)
		{
			die $caller . " found " . $what . " differs from " . $name . " at (" . $x . ", " . $y . "): " . unpack("H8", $second[$x] // "") . " instead of " . unpack("H8", $first[$x]) if(($second[$x] // "") ne $first[$x]);
		}
	}
}

sub rows_encode
{
	my ($info, $rows, $work, $name, $caller) = @_;

	my $input = $work . "/replace_input.png";
	my $palette = $work . "/replace_palette.cel";
	my $output = $work . "/replace_output.cel";

	rows_image($rows, $info->{'Width'})->write(file => $input, type => "png") or die $caller . " failed to write " . $input;

	if($info->{'Coded'})
	{
		my $ccb = pack("N18", 0, 0x47E60000 | ($info->{'Packed'} ? 0x200 : 0), 0, 0, 0, 0, 0, 0x100000, 0, 0, 0x10000, 0, 0, 0x1F001F00, $info->{'PRE0'}, $info->{'PRE1'}, $info->{'Width'}, $info->{'Height'});
		my @entries = map { $_ & 0x7FFF } @{$info->{'PLUT'}};

		write_file_raw($palette, chunks_build([{ 'ID' => "CCB ", 'Body' => $ccb }, { 'ID' => "PLUT", 'Body' => pack("N n*", scalar(@entries), @entries) . (scalar(@entries) % 2 ? "\x00\x00" : "") }]));
	}

	unlink($output);
	run_three_it("to-cel", $input, "-o", $output, "-b", $info->{'BPP'}, "--coded", $info->{'Coded'} ? "true" : "false", "--packed", $info->{'Packed'} ? "true" : "false", "--transparent", "0x00000000", "--ccb-ccbpre", "set", "--ccb-bgnd", $info->{'BGND'} ? "set" : "unset", $info->{'Coded'} ? ("--external-palette", $palette) : ());

	die $caller . " got no cel from 3it for " . $name if(!-e $output);

	my $frame = cel_frames(chunks_read(read_file_raw($output)))->[0] or die $caller . " got a cel without pixel data from 3it for " . $name;
	my ($pre0, $pre1) = unpack("x56 N N", $frame->{'CCB'}->{'Body'});

	die $caller . " got a cel of another format from 3it for " . $name . sprintf(" (preamble %08X %08X, the original has %08X %08X)", $pre0, $pre1, $info->{'PRE0'}, $info->{'PRE1'}) if($pre0 != $info->{'PRE0'} || ($info->{'Packed'} ? ($pre1 & 0x7FF) != ($info->{'PRE1'} & 0x7FF) : ($pre1 & ~0x3000) != ($info->{'PRE1'} & ~0x3000)));

	unlink($input, $palette, $output);

	return $frame->{'PDAT'}->{'Body'};
}

sub rows_pack
{
	my ($info, $values) = @_;

	my $bpp = $info->{'BPP'};
	my $offset_bits = $bpp >= 8 ? 16 : 8;
	my $data = "";

	for(my $y = 0; $y < scalar(@{$values}); $y ++)
	{
		my $row = $values->[$y];
		my $last = $#{$row};
		my @run;
		my $bits = "";

		$last -- while($last >= 0 && !defined($row->[$last]));

		for(my $x = $last; $x >= 0; $x --)
		{
			$run[$x] = !defined($row->[$x]) ? 0 : ($x < $last && defined($row->[$x + 1]) && $row->[$x + 1] == $row->[$x] && $run[$x + 1] < 64) ? $run[$x + 1] + 1 : 1;
		}

		for(my $x = 0; $x <= $last; )
		{
			my $count = 1;

			if(!defined($row->[$x]))
			{
				$count ++ while($count < 64 && !defined($row->[$x + $count]));
				$bits .= "10" . sprintf("%06b", $count - 1);
			}
			elsif($run[$x] * $bpp > 8 + $bpp)
			{
				$count = $run[$x];
				$bits .= "11" . sprintf("%06b", $count - 1) . sprintf("%0" . $bpp . "b", $row->[$x]);
			}
			else
			{
				$count ++ while($count < 64 && $x + $count <= $last && defined($row->[$x + $count]) && $run[$x + $count] * $bpp <= 8 + $bpp);
				$bits .= "01" . sprintf("%06b", $count - 1) . join("", map { sprintf("%0" . $bpp . "b", $_) } @{$row}[$x .. $x + $count - 1]);
			}

			$x += $count;
		}

		my $words = int(($offset_bits + length($bits) + 8 + 31) / 32);

		$words = 2 if($words < 2);

		die "rows_pack() packed row " . $y . " into " . $words . " words, more than a row offset can hold" if($words - 2 >= ($bpp >= 8 ? 1024 : 256));

		$bits = sprintf("%0" . $offset_bits . "b", $words - 2) . $bits;
		$data .= pack("B*", $bits . ("0" x ($words * 32 - length($bits))));
	}

	return $data;
}

sub imag_info
{
	my $chunks = $_[0];

	my ($imag) = grep { $_->{'ID'} eq "IMAG" } @{$chunks};
	my ($pdat) = grep { $_->{'ID'} eq "PDAT" } @{$chunks};
	my %info = ('Width' => 320, 'Height' => 240, 'RowBytes' => 640, 'BPP' => 16, 'PixelOrder' => 1);

	die "imag_info() found no PDAT chunk" if(!$pdat);

	@info{qw(Width Height RowBytes BPP Components Planes ColorSpace CompType HVFormat PixelOrder Version)} = unpack("N N N C C C C C C C C", $imag->{'Body'}) if($imag);

	die "imag_info() found a " . $info{'Width'} . "x" . $info{'Height'} . " image of " . $info{'BPP'} . " bpp in pixel order " . $info{'PixelOrder'} . " with " . length($pdat->{'Body'}) . " pixel bytes, which this module does not handle" if($info{'BPP'} != 16 || $info{'RowBytes'} != 2 * $info{'Width'} || length($pdat->{'Body'}) != $info{'RowBytes'} * ($info{'Height'} + ($info{'PixelOrder'} ? $info{'Height'} % 2 : 0)) || $info{'PixelOrder'} > 1);

	$info{'PDAT'} = $pdat;

	return \%info;
}

sub imag_rows
{
	my ($info, $body) = @_;

	my @rows;

	for(my $y = 0; $y < $info->{'Height'}; $y ++)
	{
		my @words = $info->{'PixelOrder'} ? (unpack("n*", substr($body, ($y >> 1) * 2 * $info->{'RowBytes'}, 2 * $info->{'RowBytes'})))[map { 2 * $_ + ($y & 1) } (0 .. $info->{'Width'} - 1)] : unpack("n" . $info->{'Width'}, substr($body, $y * $info->{'RowBytes'}, $info->{'RowBytes'}));

		push(@rows, join("", map { $wide15[$_ & 0x7FFF] //= wide15($_ & 0x7FFF) } @words));
	}

	return \@rows;
}

sub imag_image
{
	my $data = $_[0];

	my $info = imag_info(chunks_read($data));

	return rows_image(imag_rows($info, $info->{'PDAT'}->{'Body'}), $info->{'Width'});
}

sub imag_replace
{
	my ($data, $png, $work) = @_;

	my $name = ref($png) ? "the given image" : $png;
	my $chunks = chunks_read($data);
	my $info = imag_info($chunks);
	my $image = image_read($png);

	die "imag_replace() found " . $name . " is " . $image->getwidth() . "x" . $image->getheight() . ", the image is " . $info->{'Width'} . "x" . $info->{'Height'} if($image->getwidth() != $info->{'Width'} || $image->getheight() != $info->{'Height'});

	my $rows = image_rows($image);

	return $data if(join("", @{$rows}) eq join("", @{imag_rows($info, $info->{'PDAT'}->{'Body'})}));

	eval { image_check({ 'BPP' => 16, 'Coded' => 0, 'Packed' => 0, 'BGND' => 1 }, $rows, $name, "image"); 1 } or die "imag_replace() " . $@;

	if($info->{'Height'} % 2)
	{
		my $body = $info->{'PDAT'}->{'Body'};
		my @old = unpack("n*", $body);

		for(my $y = 0; $y < $info->{'Height'}; $y ++)
		{
			my @pixels = unpack("(a4)*", $rows->[$y]);

			for(my $x = 0; $x < $info->{'Width'}; $x ++)
			{
				my ($red, $green, $blue) = unpack("C3", $pixels[$x]);
				my $index = ($y >> 1) * $info->{'RowBytes'} + 2 * $x + ($y & 1);

				$old[$index] = ($old[$index] & 0x8000) | (($red >> 3) << 10) | (($green >> 3) << 5) | ($blue >> 3);
			}
		}

		$info->{'PDAT'}->{'Body'} = pack("n*", @old);
		rows_compare($rows, imag_rows($info, $info->{'PDAT'}->{'Body'}), $name, "the rebuilt image", "imag_replace()");

		return chunks_build($chunks);
	}

	my $input = $work . "/replace_input.png";
	my $output = $work . "/replace_output.imag";

	rows_image($rows, $info->{'Width'})->write(file => $input, type => "png") or die "imag_replace() failed to write " . $input;
	unlink($output);
	run_three_it("to-imag", $input, "-o", $output);

	die "imag_replace() got no image from 3it for " . $name if(!-e $output);

	my $encoded = imag_info(chunks_read(read_file_raw($output)));

	die "imag_replace() got an image of another format from 3it for " . $name if(length($encoded->{'PDAT'}->{'Body'}) != length($info->{'PDAT'}->{'Body'}) || $encoded->{'PixelOrder'} != $info->{'PixelOrder'});

	unlink($input, $output);
	$info->{'PDAT'}->{'Body'} = $encoded->{'PDAT'}->{'Body'};
	rows_compare($rows, imag_rows($info, $info->{'PDAT'}->{'Body'}), $name, "the rebuilt image", "imag_replace()");

	return chunks_build($chunks);
}

sub run_three_it
{
	my $log = `"$three_it" @{[map { "\"" . $_ . "\"" } @_]} 2>&1`;

	die "3it " . join(" ", @_) . " failed: " . $log if($? != 0 || $log =~ /ERROR/);
}

1;
