module port_scanner;
import std::io;
import std::net;
import std::time;
import std::thread::threadpool;

const MAX_PORT = 65535;
const VALID_OFFSET = 1000;

Thread[VALID_OFFSET] thread_polling;
PollWorkerArgs[VALID_OFFSET] polling_worker_args; 

struct WorkerArgs @align(64)
{
	String host;
	int port;
	Poll* location;
}

struct PollWorkerArgs @align(64)
{
	// Poll* polling_events;
	Poll[VALID_OFFSET] polling_events;
	int size;
	int offset; 
	String host;  
}

fn int generate_poll(void* args)
{
	@pool_init(mem, 1024 * 1024)
	{
		WorkerArgs* worker_arg = args;

		TcpSocket? socket = tcp::connect_async(worker_arg.host, worker_arg.port);
		if (catch err = socket) {
			*worker_arg.location = {}; 
			return -1;
		}
		// io::printfn("Initialising %s:%d", worker_arg.host, worker_arg.port); 
		*(worker_arg.location) = { .socket = socket.sock, .events = net::PollSubscribe.ANY_WRITE};
	};

	return 1;
}


fn int poll_valid_sockets (void* args) {
	PollWorkerArgs* poll_worker_args = args;

	if (catch err  = net::poll_ms(poll_worker_args.polling_events[:poll_worker_args.size], 500))
	{
		io::printn("Unable to poll properly ");
		return -1;
	}

	for (int i = 0; i < poll_worker_args.size; i++)
	{
		if (poll_worker_args.polling_events[i].revents & net::PollEvent.WRITE)
		{
			CInt socket_error = 0;
	        Socklen_t len = CInt::size;
		
	        int result = os::getsockopt(
	            poll_worker_args.polling_events[i].socket,
	            os::SOL_SOCKET,
	            os::SO_ERROR,
	            &socket_error,
	            &len
	        );
		
	        if (result != 0)
	        {
	            io::printn("Unable to retrieve socket error");
	            continue;
	        }
		
	        if (socket_error == 0)
	        {
	            io::printfn("FOUND OPEN socket at %s:%d",
	                poll_worker_args.host,
	                poll_worker_args.offset + i);
	        }
	        else
	        {
	            io::printfn("Connection failed with error: %d", socket_error);
	        }
			// io::printfn("FOUND OPEN socket at %s %s", poll_worker_args.host, poll_worker_args.offset + i);
		}

	}

	return 1;

}

fn int main(String[] args)
{

	bool finished = false;
	int total_threads_polling = 0;
	int counter = 1;
	while (!finished) {
		Poll[VALID_OFFSET] polling_events;
		// Poll* polling_events = tmalloc(VALID_OFFSET * Poll::size);
		Thread[VALID_OFFSET] threads;
		WorkerArgs[VALID_OFFSET] worker_args;
		int total_threads_initialising = 0;
		for (int i = 0; i < VALID_OFFSET; i++)
		{
			if (counter + i > MAX_PORT) {
				finished = true;
				break;
			}

			worker_args[i] = {.host = args[1], .port = counter + i, .location = &polling_events[i]};

			if (catch err = threads[i].create(&generate_poll , &worker_args[i]))
			{
				io::printfn("Unable to create thread Excuse: %s", err);
			}
			total_threads_initialising++;
		}

		for (int i = 0; i < total_threads_initialising; i++)
		{
			if (catch err = threads[i].join())
		 	{
				io::printfn("THREAD cannot join Excuse: %s ", err);
			}
		}

		polling_worker_args[total_threads_polling] = {.polling_events = polling_events, .size = total_threads_initialising, .offset = counter, .host = args[1]};

		if (catch err = thread_polling[total_threads_polling].create(&poll_valid_sockets, &polling_worker_args[total_threads_polling]))
		{
			io::printfn("Unable to create thread Excuse: %s", err);
		}
		total_threads_polling += 1;
		counter += VALID_OFFSET;
	}

	for (int i = 0; i < total_threads_polling; i++)
	{
		if (catch err = thread_polling[i].join())
		{
			io::printfn("THREAD cannot join Excuse: %s ", err);
		}
	}
	return 0;
}
