# Sed calculator by Red Void

# Spaces clearing
s/ //g

# Validation and alignment
/^[01]*[+-\*%/<>]\{1\}=*[01]*$/ b align
b error

:align
	s/^\([01]*\)\([^01]*\)\([01]*\)$/\2\n\1\n\3/
	s/\([01]*\)\n\([01]*\)$/\1\n\2\n\1\n\2/
	:align::loop
		s/\(_*\)[01]\([01]*\)\n\(_*\)[01]\([01]*\)$/\1_\2\n\3_\4/
		/[01]\n[01_]*[01]$/ b align::loop
	# The first operand is longer
	/[01]\n_*$/ { s/\([+-\*%\/<>=]*\)\n\([01]*\)\n\([01]*\)\n_*\([01]*\)\n_*$/\1\n\2\n\4 \3/ ; b align::zfill_loop }
	# The second operand is longer
	/[01]$/ { s/\([+-\*%\/<>=]*\)\n\([01]*\)\n\([01]*\)\n_*\n_*\([01]*\)$/\1\n\4 \2\n\3/ ; b align::zfill_loop }
	# Equal operands length
	s/\n[_01]*\n[_01]*$//

	:align::zfill_loop
		s/1\(0*\) /0\1 /
		/10* / b align::zfill_loop
	s/ //g

/^+/ {h ; b add}
/^-/ {h ; b sub}
/^>=/ {h ; b ge}
/^>/ {h ; b gt}
/^<=/ {h ; b le}
/^</ {h ; b lt}
/^\*/ {h ; b mul}
/^[%\/]/ {h ; b div}

:error
s/^\(.*\)$/Cannot parse the expression '\1'/
p ; d

# Do not execute unless the direct call
b end
:sub
{
	# pop the last number from the hold space to the pattern space
	g ; s/^.*\n\([^\n]*\)$/\1/ ; x ; s/^\(.*\)\n\([^\n]*\)$/\1/ ; x 
	
	# bit inversion
	s/0/_/g ; s/1/0/g ; s/_/1/g
	
	# replace the whole tail of symbols '1' with symbols '_'
	:sub::_replaceloop
		s/^\([01]*\)1\(_*\)$/\1_\2/
		/^[01]*1_*$/ b sub::_replaceloop
	
	# replace the first '0' before '_' with '1' (carry 1 to the closest possible digit)
	s/^\([01]*\)0\(_*\)$/\11\2/
	s/_/0/g
	
	# push the inverted number to the hold space
	H
	b add
}

# Do not execute unless the direct call
b end
:add
{
	# pop the last 2 numbers from the hold space to the pattern space, add the ' ' in the end of the first number
	g ; s/^.*\(\(\n[^\n]*\)\{2\}\)/\1/ ; s/^\n\(.*\)\n\(.*\)/\1 \n\2/ ; x ; s/^\(.*\)\(\n[^\n]*\)\{2\}$/\1/ ; x

	:add::loop
		# skip adding 0 bit
		/0$/ b add::continueloop 

		# replace the whole tail of symbols '1' with symbols '_'
		:add::_replaceloop
			s/^\([01]*\)1\(_*\) \(.*\)$/\1_\2 \3/
			/^[01]*1_* / b add::_replaceloop

		# replace the first '0' before '_' with '1' (carry 1 to the closest possible digit)
		s/^\([01]*\)0\(_*\) \(.*\)$/\11\2 \3/
		s/_/0/g

		:add::continueloop
		# save the intermediate result, clean the last bit
		s/^\([^ ]*\)\([^ ]\) \(.*\)\n\([^\n]*\).$/\1 \2\3\n\4/
	# continue until all the bits handled
	/^[^ ]/ b add::loop	

	# clean the space in the beginning and the \n in the end
	s/ \(.*\)\n/\1/
	b end
}

# Do not execute unless it's a direct call
b end
:mul
{
	# Pop the last two elements from the hold space to the pattern space.
	g ; s/^.*\(\(\n[^\n]*\)\{2\}\)/\1/ ; s/^\n// ; x ; s/^\(.*\)\(\n[^\n]*\)\{2\}$/\1/ ; x
	s/^\([01]*\)\n\([01]*\)$/\n\1\n \2/

	:mul::reduceloop
		/ $/ b mul::endreduceloop
		/0$/ b mul::continuereduceloop

		s/^\(.*\)\n\([^\n]*\)\n\([^\n]*\)$/\2\n\1\n\2\n\3/
		:mul::continuereduceloop
		s/^\(.*\).$/\1/
		s/^\(.*\)\n[^\n]\([^\n]*\)\n\([^\n]*\)$/\1\n\20\n\3/
		b mul::reduceloop
	
	:mul::endreduceloop
	s/^\n\([0]*\)\n $/\1\n\1\n /  # zero result hack
	s/^\(.*\)\n\([01]*\)\n $/stop\n\1/ ; s/^\(.*\)\n$/\1/
	H
	:mul::sum
		# Pop the last two elements from the hold space to the pattern space.
		g ; s/^.*\(\(\n[^\n]*\)\{2\}\)/\1/ ; s/^\n// ; x ; s/^\(.*\)\(\n[^\n]*\)\{2\}$/\1/ ; x
		# Terminate if we now have a stop flag in the pattern space.
		/stop/ b mul::sum::end

		# The clipped copy of the 'add' macros: sums two numbers in the patternspace
		s/^\([^\n]*\)\n/\1 \n/
		:mul::sum::loop
			/0$/ b mul::sum::continueloop 
			:mul::sum::_replaceloop
				s/^\([01]*\)1\(_*\) \(.*\)$/\1_\2 \3/
				/^[01]*1_* / b mul::sum::_replaceloop
			s/^\([01]*\)0\(_*\) \(.*\)$/\11\2 \3/ ; s/_/0/g
			:mul::sum::continueloop
			s/^\([^ ]*\)\([^ ]\) \(.*\)\n\([^\n]*\).$/\1 \2\3\n\4/
		/^[^ ]/ b mul::sum::loop	
		s/ \(.*\)\n/\1/

		# Put the result into hold space
		H
		b mul::sum
	:mul::sum::end
	s/^stop\n//
	b end
}

b end
:eq
{
	/^\([01]*\)\n\1$/ b eq::true 
	b eq::false
	
	:eq::true
		s/^.*$/True/
		b end
	:eq::false
		s/^.*$/False/
		b end
}

b end
:le
{
	# Pop the last two elements from the hold space to the pattern space.
	g ; s/^.*\(\(\n[^\n]*\)\{2\}\)/\1/ ; s/^\n// ; x ; s/^\(.*\)\(\n[^\n]*\)\{2\}$/\1/ ; x
	H
	/^\([01]*\)\n\1$/ b eq
	b lt
}

b end
:ge
{
	# Pop the last two elements from the hold space to the pattern space.
	g ; s/^.*\(\(\n[^\n]*\)\{2\}\)/\1/ ; s/^\n// ; x ; s/^\(.*\)\(\n[^\n]*\)\{2\}$/\1/ ; x
	H
	/^\([01]*\)\n\1$/ b eq
	b gt
}

b end
:gt
{
	# Pop the last two elements from the hold space to the pattern space.
	g ; s/^.*\(\(\n[^\n]*\)\{2\}\)/\1/ ; s/^\n// ; x ; s/^\(.*\)\(\n[^\n]*\)\{2\}$/\1/ ; x
	s/^\([01]*\)\n\([01]*\)$/\2\n\1/
	H
	b lt
}

b end
:lt
{
	# Pop the last two elements from the hold space to the pattern space.
	g ; s/^.*\(\(\n[^\n]*\)\{2\}\)/\1/ ; s/^\n// ; x ; s/^\(.*\)\(\n[^\n]*\)\{2\}$/\1/ ; x

	s/^\([01]*\)\n\([01]*\)$/ \1\n \2/
	:lt::loop
		s/^[01]* \([01]\)\([01]*\)\n[01]* \([01]\)\([01]*\)$/\1 \2\n\3 \4/
		/^0 [01]*\n1 [01]*$/ b lt::true
		/^1 [01]*\n0 [01]*$/ b lt::false
		/^1 \n1 $/ b lt::false
		/^0 \n1 0$/ b lt::false
		b lt::loop
		
	:lt::true
	s/^.*$/True/
	b end
	
	:lt::false
	s/^.*$/False/
	b end

}

b end
:div
{
	# Pop the last two elements from the hold space to the pattern space.
	g ; s/^.*\(\(\n[^\n]*\)\{2\}\)/\1/ ; s/^\n// ; x ; s/^\(.*\)\(\n[^\n]*\)\{2\}$/\1/ ; x
	/^[01]*\n0*$/ b div::divizion_by_zero
	/^0*\n[01]*$/ b div::divizion_of_zero

	# Initialization
	s/^\(0*\)\([01]*\)\n\([01]*\)$/\1 \2\n\3\n\1 \2\n\1\2/
	:div::init_loop
		s/^\([01 ]*\)\n\([01]*\)\n\([ _]*\)[01]\([01 ]*\)\n\(0*\)[01]\([01]*\)$/\1\n\2\n\3_\4\n\50\6/
		/\n[_ ]\+[01 ]\+\n/ b div::init_loop
	
	:div::loop

		s/^\([01]*\) \([01]\)\([01]*\)\n\([01]*\)\n\([_01 ]*\)\n[01]\([01]*\)$/\1 \2\3\n\4\n\5\n\6\2/
		s/^\([01 ]*\)\n\([01]*\)\n\([01_]*\) ./\1\n\2\n\3 0/

		# Comparison of remainder and divisor.
		# For this process we create auxiliary copies of R (4th string) and D (2nd string). It's just easier to work with them. 
		s/\([01]*\)\n\([01 _]*\)\n\([01]*\)$/\1\n\2\n\3\n \1\n \3/
	
		# If R == divisor then subtract
		/\([01 ]*\)\n\1$/ b div::sub 
		
		# If R > divisor then also subtract
		:div::compareloop
			s/[01]* \([01]\)\([01]*\)\n[01]* \([01]\)\([01]*\)$/\1 \2\n\3 \4/
			/0 [01]*\n1 [01]*$/ b div::sub
			/1 [01]*\n0 [01]*$/ b div::subend
			b div::compareloop
		:div::sub
			# Copy divisor and remainder one more time (divisor should be the last one this time)
			s/\([01]*\)\n\([01 _]*\)\n\([01]*\)\n[01 ]*\n[01 ]*$/\1\n\2\n\3\n\3 \n\1/
			# Transforming divisor into -divisor: inverting bits and incrementing the result
			# Inverting bits
			:div::transformloop_1
			s/\n\([1_]*\)0\([01]*\)$/\n\1_\2/
			/\n[1_]*0[01]*$/ b div::transformloop_1
			:div::transformloop_2
			s/\n\([0_]*\)1\([_1]*\)$/\n\10\2/
			/\n[0_]*1[_1]*$/ b div::transformloop_2
			:div::transformloop_3
			s/\n\([01]*\)_\([_0]*\)$/\n\11\2/
			/\n[01]*_[_0]*$/ b div::transformloop_3
			
			# Incrementing the result
			:div::incloop
				s/\n\([01]*\)1\(2*\)$/\n\12\2/
				/\n[01]*12*$/ b div::incloop
			s/\n\([01]*\)0\(2*\)$/\n\11\2/
			s/2/0/g

			# Addind the remainder to the -divisor
			:div::addloop
				# skip adding 0 bit
				/0$/ b div::continue_addloop 

				# replace the whole tail of symbols '1' with symbols '2' (_ is occupied by Q)
				:div::2replaceloop
					s/\([01]*\)1\(2*\) \([01]*\)\n\([01]*\)$/\12\2 \3\n\4/
					/[01]*12* [01]*\n[01]*$/ b div::2replaceloop
				# replace the first '0' before '2' with '1' (carry 1 to the closest possible digit)
				s/\n\([01]*\)0\(2*\) \([01]*\)\n\([01]*\)$/\n\11\2 \3\n\4/
				s/2/0/g
				:div::continue_addloop
				# save the intermediate result, clean the last bit
				s/\([^ ]*\)\([^ ]\) \([01]*\)\n\([^\n]*\)[^\n]$/\1 \2\3\n\4/
				# continue until all the bits handled
				/\n[^ ][^\n]*\n[^\n]*$/ b div::addloop
			s/^\([01 ]*\)\n\([01]*\)\n\([_ 01]*\)\n\([01]*\)\n \([01]*\)/\1\n\2\n\3\n\5\n\5/
		s/^\([01 ]*\)\n\([01]*\)\n\([01_]*\) ./\1\n\2\n\3 1/

		:div::subend
		# Clearing the comparison procedure artifacts
		s/\n\([01 ]*\)\n\([01 ]*\)$//
		
		s/^\([01 ]*\)\n\([01]*\)\n\([01_]*\) \(.\)/\1\n\2\n\3\4 /
		s/^\([01]*\) \([01]\)/\1\2 /
		/^[01]* [01]/ b div::loop

	s/ //g ; s/_/0/g
	s/^[01]*\n[01]*\n\([01]*\)\n\([01]*\)$/\1\n\2/
	H ; x
	/^%/ s/^%\n[01]*\n\([01]*\)$/\1/
	/^\// s/^\/\n\([01]*\)\n[01]*$/\1/
	b end

	:div::divizion_by_zero
	s/^.*$/Error: divizion by zero/
	b end
	
	:div::divizion_of_zero
	s/^\(0*\)\n.*$/\1\n\1/
	b end
}

:end
p ; d
