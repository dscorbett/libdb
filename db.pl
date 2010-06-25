#!/usr/bin/perl

use Date::Calc qw /check_date Delta_Days/;
use strict;
#use Unicode::Collate;
use warnings;

my $line = 0;
my %type = ('"' => 1, "#" => 1, "?" => 1, "-" => 1);
my %item;

while (<DATA>) {
  $line++;
  next if (/^\s*$/);
  next if (/^\s*#/);
  unless (/^\s*(\S+?)\s*:\s*(.+?)\s*$/) {
    warn "Line $line: Invalid syntax\n";
    next;
  }
  if ($1 eq "Define") {
    my @field = parse ($2);
    my $type = shift @field;
    if ($type =~ /^["#?-]$/) {
      warn "Line $line: Attempted redefinition of a reserved type\n";
    } elsif ($type eq "Define") {
      warn "Line $line: Attempted definition of Define\n";
    } elsif ($type =~ /:/) {
      warn "Line $line: Attempted definition with a colon\n";
    } elsif (exists $type{$type}) {
      warn "Line $line: Duplicate $type definition\n";
    } else {
      my %names = ();
      foreach (@field) {
        if (/^([.+*]?)(([^:]+):|(.))(.+?)(=(.+))?$/) {
          my ($quant, $type2, $name, $default) = ($1, $2, $5, $7);
          $default = "" unless (defined $default);
          $type2 =~ s/:$//;
#          print "$quant\t$type2\t$name\t$default\n";
          unless (exists $type{$type2}) {
            warn "Line $line: Nonexistent type: $type2\n";
            next;
          }
          if (exists $names{$name}) {
            warn "Line $line: Duplicate variable name: $name\n";
            next;
          }
          $names{$name} = 1;
          $quant = "*" if ($type2 eq "?");
          $type{$type}{$name} = [$quant, $type2, $default];
        } else {
          warn "Line $line: Insignificant drivel: $_\n";
          next;
        }
      }
=pod
      foreach my $a (sort keys %type) {
        print "$a:\n";
        next if (ref \$type{$a} eq "SCALAR");
        foreach my $b (sort keys %{$type{$a}}) {
          print "  $b:";
          foreach my $c (@{$type{$a}{$b}}) {
            print " $c";
          }
          print "\n";
        }
      }
=cut
    }
  } elsif (exists $type{$1}) {
    my @field = parse ($2);
    my ($type, $id) = ($1, shift @field);
    print "$type: $id\n";
    if (exists $item{$type}{$id}) {
      warn "Line $line: Duplicate $type name: $id\n";
      next;
    }
    foreach (@field) {
      my ($key, $value);
      if (/^(.+?)=(.*)$/) {
        ($key, $value) = ($1, $2);
      } elsif (/^(.+)$/) {
        $key = $1;
      }
      warn "Line $line: Invalid $type argument: $key\n" and next unless (exists $type{$type}{$key});
      next if (!defined $value && $type{$type}{$key}[1] ne "?");
      $value = 1 if ($type{$type}{$key}[1] eq "?" && (!defined $value || $value !~ /^0+$/));
      $value = 0 if ($type{$type}{$key}[1] eq "?" && defined $value && $value =~ /^0+$/);
      $item{$type}{$id}{$key} = exists $item{$type}{$id}{$key} ? "$item{$type}{$id}{$key}\n$value" : $value;
      print "  $key => $value\n";
    }
    foreach my $key (sort keys %{$type{$type}}) {
      warn "Line $line: Omitted mandatory argument: $key\n" if ($type{$type}{$key}[0] !~ /[.*]/ && !exists $item{$type}{$id}{$key});
      $item{$type}{$id}{$key} = $type{$type}{$key}[2] if (!defined $item{$type}{$id}{$key});
      my @multiple = split /\n/, $item{$type}{$id}{$key};
      foreach my $piece (@multiple) {
        if ($type{$type}{$key}[0] !~ /[+*]/) {
          warn "Line $line: Multiple values for $key\n";
          @multiple = ($piece);
        }
        if ($type{$type}{$key}[1] eq '"') {
          
        } elsif ($type{$type}{$key}[1] eq "#") {
          warn "Line $line: $key should be numeric\n" if ($item{$type}{$id}{$key} !~ /^-?\d+$/);
          $item{$type}{$id}{$key} =~ s/^(-?)0+(.)/$1$2/;
          $item{$type}{$id}{$key} = "0" if ($item{$type}{$id}{$key} eq "-0");
        } elsif ($type{$type}{$key}[1] eq "?") {
          
        } elsif ($type{$type}{$key}[1] eq "-") {
          my $iso8601 = 1;
          my @duration = split /\//, $item{$type}{$id}{$key};
          warn "Line $line: $key should be a valid ISO date or duration\n" and $iso8601 = 0 if ($#duration >= 2 || $item{$type}{$id}{$key} =~ /^\/|\/$/);
          my @ymd;
          foreach (@duration) {
            warn "Line $line: $key should be a valid ISO date\n" and $iso8601 = 0 unless ($_ =~ /^\d{4}(-\d\d){0,2}$/);
            my ($year, $month, $day) = (0, 1, 1);
            $year = $1 if ($_ =~ /^(\d{4})/);
            $month = $1 if ($_ =~ /^\d{4}-(\d\d)/);
            $day = $1 if ($_ =~ /^\d{4}-\d\d-(\d\d)/);
            warn "Line $line: $key should be a valid ISO date (not $year-$month-$day)\n" and $iso8601 = 0 and next unless (!$iso8601 || check_date ($year, $month, $day));
            push @ymd, $year, $month, $day;
          }
          if ($#duration == 0) {
            push @duration, $duration[0] if ($#duration == 0);
            push @ymd, @ymd;
          }
          warn "Line $line: Backwards duration for $key\n" and $iso8601 = 0 if ($iso8601 && $item{$type}{$id}{$key} ne "" && Delta_Days (@ymd) < 0);
          $item{$type}{$id}{$key} = join "/", @duration;
        } else {
          warn "Line $line: Reference to a nonexistent $type{$type}{$key}[1]\n" and $item{$type}{$id}{$key} = $type{$type}{$key}[2] unless ($item{$type}{$id}{$key} eq "" || exists $item{$type{$type}{$key}[1]}{$item{$type}{$id}{$key}});
        }
      }
    }
    foreach (sort keys %{$item{$type}{$id}}) {
      print "  $_:\t$item{$type}{$id}{$_}\n";
    }
  } else {
    warn "Line $line: Unknown type\n";
  }
}

sub parse {
  my @args = split / /, shift;
  my $concatenate = 0;
  for (my $_ = 0; $_ <= $#args; $_++) {
    if ($concatenate) {
      $args[$_ - 1] .= " $args[$_]";
      splice @args, $_, 1;
      $_--;
    }
    $concatenate = 1 if ($args[$_] =~ /^[^=]+=".*[^"]$/);
    $concatenate = 0 if ($args[$_] =~ /^[^=]+=.*"$/);
    $args[$_] = "$1$2" if ($args[$_] =~ /^([^=]+=)"(.+)"$/);
  }
  warn "Line $line: Unmatched quotation mark\n" if ($concatenate);
  return @args;
}

__DATA__
Define: Language "name
Language: en name=English
Define: Author "prename "surname -life
Define: Series "name
Define: Book *"article "title +Author:author ~Series:series ?ss ?read *-date +Language:language #year *"aka
Author: foo prename=Melancore surname=Obarescou life=1922-09-22/1980-12-29
Book: robbie title="Colossal Cave" title="thing" author=foo language=en year=1977 read=0