.NOTPARALLEL:
.PHONY: all test clean
all test clean:
	@sh build/contributor.sh $@
