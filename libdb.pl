#!/usr/bin/perl

use strict;
use warnings;

use constant A_PRENAME  => 0;
use constant A_SURNAME  => 1;
use constant A_SUFFIX   => 2;
use constant A_BIRTH    => 3;
use constant A_DEATH    => 4;

use constant B_ARTICLE  => 0;
use constant B_TITLE    => 1;
use constant B_AUTHOR   => 2;
use constant B_SERIES   => 3;
use constant B_YEAR     => 4;
use constant B_LANGUAGE => 5;
use constant B_AKA      => 6;
use constant B_READ     => 7;
use constant B_BEGUN    => 8;
use constant B_ENDED    => 9;

use constant S_ARTICLE  => 0;
use constant S_TITLE    => 1;
use constant S_SERIES   => 2;
use constant S_LANGUAGE => 3;
use constant S_AKA      => 4;

my %author;
my %book;
my %series;
my $indent = 0;

while (<DATA>) {
  chomp;
  my @field = split /;/;
  my ($type, $id) = (shift @field, shift @field);
  if ("A" eq uc $type) {
    $author{$id} = [@field] if (@field == 5);
  } elsif ("B" eq uc $type) {
    $book{$id} = [@field] if (@field == 10);
  } elsif ("S" eq uc $type) {
    $series{$id} = [@field] if (@field == 5);
  }
}

my @bk;

while (<>) {
  if (/^q$/) {
    die "Quit.\n";
  } elsif (/^a$/) {
    authorlist ();
  } elsif (/^b$/) {
    booklist ();
  } elsif (/^s$/) {
    serieslist ();
  }
}

sub list {
  my $string = shift;
  eval "my \@arr = \@$string";
  if ($@) {
    warn "\@$string does not exist\n";
    return;
  }
  eval "foreach my \$x (\@$string) { ind (join \";\", \@\$x); ind (\"\\n\") }";
}

sub authorlist {
  foreach my $id (sort keys %author) {
    author ($id);
    my %filter = ("author" => $id);
=pod
    foreach my $key (sort keys %filter) {
      ind ("'$key' => '$filter{$key}'\n");
    }
=cut
    $indent++;
    booklist (\%filter);
    $indent--;
  }
}

sub author {
  my $id = shift;
  unless (exists $author{$id}) {
    warn "$id doesn't exist! Probably a pseudonym...\n";
    return;
  }
  ind ("");
  print "$author{$id}[A_PRENAME] " unless ($author{$id}[A_PRENAME] eq "");
  print $author{$id}[A_SURNAME];
  print " $author{$id}[A_SUFFIX]" unless ($author{$id}[A_SUFFIX] eq "");
  print "\n";
}

sub booklist {
  my $cond = "";
  if (defined $_[0]) {
    my %filter = %{(shift)};
    my @cond;
    foreach my $key (sort keys %filter) {
      if ($key eq "author") {
        push @cond, "\$book{\$id}[" . B_AUTHOR . "] =~ /\\s*$filter{$key}\\s*/";
      } elsif ($key eq "series") {
        push @cond, "\$book{\$id}[" . B_SERIES . "] =~ /\\s*$filter{$key}\\s*/";
      }
    }
    $cond = join " && ", @cond;
    $cond = "1" unless (length $cond);
  } else {
    $cond = "1";
  }
  foreach my $id (sort keys %book) {
    eval "book (\$id) if ($cond)";
  }
}

sub book {
  my $id = shift;
  unless (exists $book{$id}) {
    warn "$id doesn't exist!\n";
    return;
  }
  ind ("");
  print "$book{$id}[B_ARTICLE] " unless ($book{$id}[B_ARTICLE] eq "");
  print "$book{$id}[B_TITLE]\n";
}

sub serieslist {
  my $cond = "";
  if (defined $_[0]) {
    my %filter = %{(shift)};
    my @cond;
    foreach my $key (sort keys %filter) {
      if ($key eq "series") {
        push @cond, "\$series{\$id}[" . S_SERIES . "] =~ /\\s*$filter{$key}\\s*/";
      }
    }
    $cond = join " && ", @cond;
    $cond = "1" unless (length $cond);
  } else {
    $cond = "1";
  }
  foreach my $id (sort keys %series) {
    eval <<EVAL;
    if ($cond) {
      series (\$id);
      \$indent++;
      my \%filter = (\"series\" => \$id);
      serieslist (\\\%filter);
      booklist (\\\%filter);
      \$indent--;
    }
EVAL
  }
}

sub series {
  my $id = shift;
  unless (exists $series{$id}) {
    warn "$id doesn't exist!\n";
    return;
  }
  ind ("");
  print "$series{$id}[S_ARTICLE] " unless ($series{$id}[S_ARTICLE] eq "");
  print "$series{$id}[S_TITLE]\n";
}

sub ind {
  print ("  " x $indent . shift);
}

__DATA__
A;asimov_isaac;Isaac;Asimov;;1920;1992
A;aiken_joan;Joan;Aiken;;1924;2004
B;asimov_robbie;;Robbie;asimov_isaac;asimov_robot asimov_extended_foundation;1940;en;Strange Playfellow;1;;?
B;asimov_runaround;;Runaround;asimov_isaac;asimov_robot asimov_extended_foundation;1942;en;;1;;?
B;asimov_sally;;Sally;asimov_isaac;asimov_robot;1953;en;;1;;?
S;asimov_extended_foundation;The;Extended Foundation Series;;;?
S;asimov_robot;The;Robot Series;asimov_extended_foundation;;?
S;asimov_empire;The;Empire Series;asimov_extended_foundation;;?
S;asimov_foundation;The;Foundation Series;asimov_extended_foundation;;?