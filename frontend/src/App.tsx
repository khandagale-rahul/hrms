import { Container, Title } from "@mantine/core";
import { Outlet } from "react-router";

function App() {
  return (
    <Container py="md">
      <Title order={1} mb="md">
        ACME Salary Manager
      </Title>
      <Outlet />
    </Container>
  );
}

export default App;
