defmodule Testcontainers.DockerUrl do
  @moduledoc false

  def construct(docker_host) do
    case URI.parse(docker_host) do
      %URI{scheme: "unix", path: path} ->
        "http+unix://#{URI.encode_www_form(path)}"

      %URI{scheme: "tcp"} = uri ->
        if tls_verify?() do
          URI.to_string(%{uri | scheme: "https"})
        else
          URI.to_string(%{uri | scheme: "http"})
        end

      %URI{scheme: "https"} = uri ->
        URI.to_string(uri)

      %URI{scheme: "http"} = uri ->
        URI.to_string(uri)

      %URI{scheme: _, authority: _} = uri ->
        uri
    end
  end

  def test_docker_host(docker_host) do
    base_url = construct(docker_host)
    client = Tesla.client([], {Tesla.Adapter.Hackney, hackney_options(base_url)})

    case Tesla.get(client, "#{base_url}/_ping") do
      {:ok, _response} ->
        :ok

      {:error, reason} ->
        {:error, reason}
    end
  end

  @doc """
  Returns true if the URL points at a Unix domain socket (`http+unix` scheme).
  """
  def unix_socket?(url) when is_binary(url) do
    case URI.parse(url) do
      %URI{scheme: "http+unix"} -> true
      _ -> false
    end
  end

  def unix_socket?(_), do: false

  @doc """
  Hackney options needed to reach the given Docker URL.

  hackney >= 4.0 only pools TCP connections: a pooled `http+unix` request is
  checked out as plain TCP to a host named after the socket path and fails
  with `:nxdomain`. Unix socket requests therefore bypass the pool.
  """
  def hackney_options(url) do
    if unix_socket?(url), do: [pool: false], else: []
  end

  @doc """
  Returns true if `DOCKER_TLS_VERIFY` is set to a truthy value (`"1"` or `"true"`).
  """
  def tls_verify? do
    case System.get_env("DOCKER_TLS_VERIFY") do
      "1" -> true
      "true" -> true
      _ -> false
    end
  end

  @doc """
  Returns true if the URL uses the `https` scheme.
  """
  def https?(url) when is_binary(url) do
    case URI.parse(url) do
      %URI{scheme: "https"} -> true
      _ -> false
    end
  end

  def https?(_), do: false
end
