import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { BrowserRouter, Route, Routes } from "react-router";
import { StatusPage } from "./pages/StatusPage";

const queryClient = new QueryClient();

export function App() {
  return (
    <QueryClientProvider client={queryClient}>
      <BrowserRouter>
        <Routes>
          <Route path="/" element={<StatusPage />} />
        </Routes>
      </BrowserRouter>
    </QueryClientProvider>
  );
}
